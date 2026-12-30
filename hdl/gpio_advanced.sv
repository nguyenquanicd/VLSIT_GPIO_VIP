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
  always @(posedge ref_clk) begin
    real ga,gb,gu,gd,total,steady,dt;
    dt=$realtime-previous; previous=$realtime;
    if(ra<=0 || rb<=0 || rpull<=0 || cap_pf<=0 || vdd<=0) $fatal(1,"Invalid pad model");
    for(int i=0;i<N;i++) begin
      ga=enable_a[i]?1.0/ra:0.0; gb=enable_b[i]?1.0/rb:0.0;
      gu=pull_high[i]?1.0/rpull:0.0; gd=pull_low[i]?1.0/rpull:0.0;
      total=ga+gb+gu+gd;
      contention[i]=enable_a[i] && enable_b[i] && drive_a[i]!=drive_b[i];
      begin
        real current,remaining,g,bias,limit_v,after_v,span;
        current=injection_a[i]-leakage_a[i]+vdd*(ga*drive_a[i]+gb*drive_b[i]+gu);
        remaining=dt;
        // With constant sources a monotone trajectory crosses at most two knees.
        repeat(3) if(remaining>0) begin
          g=total; bias=current; limit_v=0;
          if(clamp_ohm>0) begin
            if(voltage[i]>vdd+knee_v || (voltage[i]==vdd+knee_v && current>g*voltage[i]))
              limit_v=vdd+knee_v;
            else if(voltage[i]<-knee_v || (voltage[i]==-knee_v && current<g*voltage[i]))
              limit_v=-knee_v;
            if(voltage[i]>vdd+knee_v || voltage[i]<-knee_v ||
               (voltage[i]==vdd+knee_v && current>g*voltage[i]) ||
               (voltage[i]==-knee_v && current<g*voltage[i])) begin
              g+=1.0/clamp_ohm; bias+=limit_v/clamp_ohm;
            end
          end
          if(g>0) begin
            steady=bias/g;
            after_v=steady+(voltage[i]-steady)*$exp(-1000.0*remaining*g/cap_pf);
          end else after_v=voltage[i]+1000.0*remaining*bias/cap_pf;
          span=remaining;
          if(clamp_ohm>0) for(int j=0;j<2;j++) begin
            real boundary,cross_ns;
            boundary=j?vdd+knee_v:-knee_v;
            if((after_v-boundary)*(voltage[i]-boundary)<0) begin
              if(g>0) cross_ns=-$ln((boundary-steady)/(voltage[i]-steady))*cap_pf/(1000.0*g);
              else cross_ns=(boundary-voltage[i])*cap_pf/(1000.0*bias);
              if(cross_ns<span) begin span=cross_ns; limit_v=boundary; end
            end
          end
          voltage[i]=span<remaining?limit_v:after_v; remaining-=span;
        end
        clamp_a[i]=0;
        if(clamp_ohm>0 && voltage[i]>vdd+knee_v) clamp_a[i]=(voltage[i]-vdd-knee_v)/clamp_ohm;
        if(clamp_ohm>0 && voltage[i]<-knee_v) clamp_a[i]=(voltage[i]+knee_v)/clamp_ohm;
      end
      current_a[i]=(vdd*drive_a[i]-voltage[i])*ga;
      current_b[i]=(vdd*drive_b[i]-voltage[i])*gb;
      sampled[i]=voltage[i]<low_ratio*vdd?1'b0:(voltage[i]>high_ratio*vdd?1'b1:1'bx);
    end
  end
endinterface
