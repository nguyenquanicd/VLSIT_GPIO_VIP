// SPDX-License-Identifier: Apache-2.0

interface gpio_analog_if #(parameter int N=32)(input logic ref_clk,
    input logic [N-1:0] drive_a,enable_a,drive_b,enable_b,pull_high,pull_low);
  timeunit 1ns; timeprecision 1ps;
  real voltage[N],current_a[N],current_b[N];
  real vdd=3.3,cap_pf=15.0,ra=35.0,rb=35.0,rpull=47000.0;
  real low_ratio=0.3,high_ratio=0.7;
  logic [N-1:0] sampled,contention;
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
      if(total>0) begin
        steady=vdd*(ga*drive_a[i]+gb*drive_b[i]+gu)/total;
        voltage[i]=steady+(voltage[i]-steady)*$exp(-1000.0*dt*total/cap_pf);
      end
      current_a[i]=(vdd*drive_a[i]-voltage[i])*ga;
      current_b[i]=(vdd*drive_b[i]-voltage[i])*gb;
      sampled[i]=voltage[i]<low_ratio*vdd?1'b0:(voltage[i]>high_ratio*vdd?1'b1:1'bx);
    end
  end
endinterface
