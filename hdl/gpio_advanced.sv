// SPDX-License-Identifier: Apache-2.0

interface gpio_analog_if #(parameter int N=32)(input logic ref_clk,
    input logic [N-1:0] drive_a,enable_a,drive_b,enable_b,pull_high,pull_low);
  timeunit 1ns; timeprecision 1ps;
  real voltage[N],current_a[N],current_b[N];
  real vdd=3.3,cap_pf=15.0,ra=35.0,rb=35.0,rpull=47000.0;
  real low_ratio=0.3,high_ratio=0.7;
  logic [N-1:0] sampled,contention;
  real leakage_a[N],injection_a[N],clamp_a[N];
  real knee_v=0.6,clamp_ohm=0;
  typedef struct {
    real supply_v, capacitance_pf;
    real driver_a_ohm, driver_b_ohm;
    real pull_up_ohm, pull_down_ohm;
    real low, high, knee, clamp_resistance;
    bit schmitt;
  } pad_calibration_t;
  pad_calibration_t pad_calibration[N];
  bit [N-1:0] calibrated;
  real keeper_ohm[N],keeper_current_a[N];
  logic [N-1:0] keeper_last='x;
  bit started_sampling;

  function automatic bit configure_keeper(input int index,input real resistance_ohm);
    if(started_sampling || index<0 || index>=N || resistance_ohm<0) return 0;
    keeper_ohm[index]=resistance_ohm;
    return 1;
  endfunction

  function automatic bit set_pad_calibration(
      int index, real supply_v, capacitance_pf, driver_a_ohm, driver_b_ohm,
      real pull_up_ohm, pull_down_ohm, low, high, knee, clamp_resistance,
      bit schmitt=0);
    if (index<0 || index>=N || !(supply_v>0 && capacitance_pf>0 &&
        driver_a_ohm>0 && driver_b_ohm>0 && pull_up_ohm>0 && pull_down_ohm>0 &&
        low>=0 && high>low && high<=1 && knee>=0 && clamp_resistance>=0))
      return 0;
    pad_calibration[index]='{supply_v,capacitance_pf,driver_a_ohm,driver_b_ohm,
                            pull_up_ohm,pull_down_ohm,low,high,knee,
                            clamp_resistance,schmitt};
    calibrated[index]=1;
    return 1;
  endfunction

  function automatic bit load_pad(string filename);
    int fd,n;
    real supply,cap,a,b,p,lo,hi,k,r;
    fd=$fopen(filename,"r"); if(!fd) return 0;
    n=$fscanf(fd,"%f %f %f %f %f %f %f %f %f",supply,cap,a,b,p,lo,hi,k,r);
    $fclose(fd);
    if(n!=9 || supply<=0 || cap<=0 || a<=0 || b<=0 || p<=0 ||
       lo<0 || hi<=lo || hi>1 || k<0 || r<0) return 0;
    vdd=supply; cap_pf=cap; ra=a; rb=b; rpull=p;
    low_ratio=lo; high_ratio=hi; knee_v=k; clamp_ohm=r;
    return 1;
  endfunction
  realtime previous=0;
  // For event-driven integration, also sample on every digital input change.
  bit track_edges=0,have_sample;
  logic [N-1:0] held_a,held_b,held_ea,held_eb,held_up,held_down;
  real held_inj[N],held_leak[N];
  event update_current;
  task automatic step_pad();
    logic [N-1:0] a,b,ea,eb,pu,pd;
    bit use_previous;
    real ga,gb,gu,gd,total,steady,dt;
    started_sampling=1;
    use_previous=track_edges && have_sample;
    a=use_previous?held_a:drive_a; b=use_previous?held_b:drive_b;
    ea=use_previous?held_ea:enable_a; eb=use_previous?held_eb:enable_b;
    pu=use_previous?held_up:pull_high; pd=use_previous?held_down:pull_low;
    dt=$realtime-previous; previous=$realtime;
    if(ra<=0 || rb<=0 || rpull<=0 || cap_pf<=0 || vdd<=0) $fatal(1,"Invalid pad model");
    for(int i=0;i<N;i++) begin
      pad_calibration_t pad;
      real gkeep,keeper_v;
      bit can_learn;
      if (calibrated[i]) pad=pad_calibration[i];
      else pad='{vdd,cap_pf,ra,rb,rpull,rpull,low_ratio,high_ratio,knee_v,clamp_ohm,1'b0};
      ga=ea[i]?1.0/pad.driver_a_ohm:0.0; gb=eb[i]?1.0/pad.driver_b_ohm:0.0;
      gu=pu[i]?1.0/pad.pull_up_ohm:0.0; gd=pd[i]?1.0/pad.pull_down_ohm:0.0;
      gkeep=0.0; keeper_v=0.0;
      if(keeper_ohm[i]>0 && !$isunknown(keeper_last[i])) begin
        gkeep=1.0/keeper_ohm[i];
        keeper_v=keeper_last[i] ? pad.supply_v : 0.0;
      end
      total=ga+gb+gu+gd+gkeep;
      can_learn=keeper_ohm[i]>0 && !$isunknown({ea[i],eb[i],pu[i],pd[i]}) &&
                (!ea[i] || !$isunknown(a[i])) && (!eb[i] || !$isunknown(b[i])) &&
                ((ea[i] && !eb[i]) || (!ea[i] && eb[i]) ||
                 (ea[i] && eb[i] && a[i]===b[i]) ||
                 (!ea[i] && !eb[i] && (pu[i]^pd[i])));
      contention[i]=enable_a[i] && enable_b[i] && drive_a[i]!=drive_b[i];
      begin
        real current,remaining,g,bias,limit_v,after_v,span;
        current=(use_previous?held_inj[i]-held_leak[i]:injection_a[i]-leakage_a[i])
               +pad.supply_v*(ga*a[i]+gb*b[i]+gu)+gkeep*keeper_v;
        held_inj[i]=injection_a[i]; held_leak[i]=leakage_a[i];
        remaining=dt;
        // With constant sources a monotone trajectory crosses at most two knees.
        repeat(3) if(remaining>0) begin
          g=total; bias=current; limit_v=0;
          if(pad.clamp_resistance>0) begin
            if(voltage[i]>pad.supply_v+pad.knee || (voltage[i]==pad.supply_v+pad.knee && current>g*voltage[i]))
              limit_v=pad.supply_v+pad.knee;
            else if(voltage[i]<-pad.knee || (voltage[i]==-pad.knee && current<g*voltage[i]))
              limit_v=-pad.knee;
            if(voltage[i]>pad.supply_v+pad.knee || voltage[i]<-pad.knee ||
               (voltage[i]==pad.supply_v+pad.knee && current>g*voltage[i]) ||
               (voltage[i]==-pad.knee && current<g*voltage[i])) begin
              g+=1.0/pad.clamp_resistance; bias+=limit_v/pad.clamp_resistance;
            end
          end
          if(g>0) begin
            steady=bias/g;
            after_v=steady+(voltage[i]-steady)*$exp(-1000.0*remaining*g/pad.capacitance_pf);
          end else after_v=voltage[i]+1000.0*remaining*bias/pad.capacitance_pf;
          span=remaining;
          if(pad.clamp_resistance>0) for(int j=0;j<2;j++) begin
            real boundary,cross_ns;
            boundary=j?pad.supply_v+pad.knee:-pad.knee;
            if((after_v-boundary)*(voltage[i]-boundary)<0) begin
              if(g>0) cross_ns=-$ln((boundary-steady)/(voltage[i]-steady))*pad.capacitance_pf/(1000.0*g);
              else cross_ns=(boundary-voltage[i])*pad.capacitance_pf/(1000.0*bias);
              if(cross_ns<span) begin span=cross_ns; limit_v=boundary; end
            end
          end
          voltage[i]=span<remaining?limit_v:after_v; remaining-=span;
        end
        clamp_a[i]=0;
        if(pad.clamp_resistance>0 && voltage[i]>pad.supply_v+pad.knee) clamp_a[i]=(voltage[i]-pad.supply_v-pad.knee)/pad.clamp_resistance;
        if(pad.clamp_resistance>0 && voltage[i]<-pad.knee) clamp_a[i]=(voltage[i]+pad.knee)/pad.clamp_resistance;
      end
      current_a[i]=enable_a[i]?(pad.supply_v*drive_a[i]-voltage[i])/pad.driver_a_ohm:0;
      current_b[i]=enable_b[i]?(pad.supply_v*drive_b[i]-voltage[i])/pad.driver_b_ohm:0;
      if(can_learn) begin
        if(voltage[i]<pad.low*pad.supply_v) keeper_last[i]=1'b0;
        else if(voltage[i]>pad.high*pad.supply_v) keeper_last[i]=1'b1;
      end
      keeper_current_a[i]=0.0;
      if(keeper_ohm[i]>0 && !$isunknown(keeper_last[i]))
        keeper_current_a[i]=((keeper_last[i]?pad.supply_v:0.0)-voltage[i])/keeper_ohm[i];
      if (voltage[i]<pad.low*pad.supply_v) sampled[i]=1'b0;
      else if (voltage[i]>pad.high*pad.supply_v) sampled[i]=1'b1;
      else if (!pad.schmitt) sampled[i]=1'bx;
    end
    held_a=drive_a; held_b=drive_b; held_ea=enable_a; held_eb=enable_b;
    held_up=pull_high; held_down=pull_low; have_sample=1;
  endtask
  always @(posedge ref_clk) step_pad();
  always @(drive_a or drive_b or enable_a or enable_b or pull_high or pull_low
           or update_current or track_edges) if(track_edges) step_pad();
  function automatic void set_current(int pad,real injected,leakage);
    if(pad<0 || pad>=N) $fatal(1,"GPIO pad");
    injection_a[pad]=injected; leakage_a[pad]=leakage;
    ->update_current;
  endfunction
endinterface

interface gpio_phase_if #(parameter int N=32)(input logic clk,rst_n,
    inout wire [N-1:0] pads);
  timeunit 1ns; timeprecision 1ps;
  logic [N-1:0] out_data='0,oe='0;
  wire [N-1:0] pin_in=pads;
  initial if(N<1) $fatal(1,"GPIO phase port needs a positive width");
  always @(negedge rst_n) idle();
  for(genvar k=0;k<N;k++) assign pads[k]=(rst_n===1 && oe[k])?out_data[k]:1'bz;
  task automatic idle(); out_data='0; oe='0; endtask
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask
  `include "gpio_pin_program.svh"
endinterface


// Observe resolved pads without adding another pad driver.
interface gpio_irq_if #(parameter int N=32)(
    input logic clk,rst_n,
    input wire [N-1:0] pads,
    input logic [N-1:0] clear_pending,test_event,
    output logic [N-1:0] pending,event_samples,
    output wire [N-1:0] irq);
  timeunit 1ns; timeprecision 1ps;

  bit [N-1:0] rise_enable,fall_enable,high_enable,low_enable;
  bit [N-1:0] irq_enable;
  int unsigned stable_clocks=1;
  int unsigned rise_ticks[N]='{default:0},fall_ticks[N]='{default:0};
  logic [N-1:0] filtered;
  bit [N-1:0] qualified,unknown_seen;
  gpio_filter_pkg::pin_filter #(N) filter;

  initial if(N<1) $fatal(1,"GPIO interrupt port needs a positive width");
  assign irq=(rst_n===1)?(pending & irq_enable):'0;

  always @(posedge clk or negedge rst_n) begin
    if(rst_n!==1) begin
      filter=null;
      filtered<='x; qualified<='0; unknown_seen<='0;
      pending<='0; event_samples<='0;
    end else begin
      bit [N-1:0] events,clear_mask;
      if(filter==null) filter=new('x);
      filter.rise_ticks=rise_ticks;
      filter.fall_ticks=fall_ticks;
      filter.sample(pads,stable_clocks);
      filtered<=filter.accepted;
      qualified<=filter.qualified;
      unknown_seen<=filter.unknown_seen;
      foreach(events[i]) begin
        events[i]=(rise_enable[i] && filter.rose[i]) ||
                  (fall_enable[i] && filter.fell[i]) ||
                  (high_enable[i] && filter.accepted[i]===1'b1) ||
                  (low_enable[i] && filter.accepted[i]===1'b0) ||
                  test_event[i]===1'b1;
        clear_mask[i]=clear_pending[i]===1'b1;
      end
      // A fresh event survives a simultaneous write-one clear.
      pending<=(pending & ~clear_mask) | events;
      event_samples<=events;
    end
  end
endinterface
