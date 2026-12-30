// SPDX-License-Identifier: Apache-2.0
package gpio_filter_pkg;
  timeunit 1ns; timeprecision 1ps;
  class pin_filter #(int N=32);
    int unsigned rise_ticks[N],fall_ticks[N],streak[N];
    logic [N-1:0] accepted,candidate;
    bit [N-1:0] rose,fell,unknown_seen,qualified;
    function new(input logic [N-1:0] initial_value);
      accepted=initial_value; candidate=initial_value;
      foreach(streak[k]) unknown_seen[k]=$isunknown(initial_value[k]);
    endfunction
    function void sample(input logic [N-1:0] raw,input int unsigned fallback);
      rose=0; fell=0; qualified=0;
      foreach(streak[k]) begin
        int unsigned limit;
        if($isunknown(raw[k])) begin
          accepted[k]=raw[k]; unknown_seen[k]=1; streak[k]=0;
          continue;
        end
        limit=raw[k]?rise_ticks[k]:fall_ticks[k];
        if(!limit) limit=fallback?fallback:1;
        if(!streak[k] || candidate[k]!==raw[k]) begin
          candidate[k]=raw[k]; streak[k]=1;
        end else if(streak[k]<limit) streak[k]++;
        if(streak[k]>=limit) begin
          qualified[k]=1;
          rose[k]=accepted[k]===0 && raw[k]===1;
          fell[k]=accepted[k]===1 && raw[k]===0;
          accepted[k]=raw[k];
        end
      end
    endfunction
  endclass
endpackage

interface gpio_if(input logic clk, rst_n);
  timeunit 1ns; timeprecision 1ps;
  // Only the active agent calls idle and transfer. Wire inputs to external pins.
  logic [31:0] out_data;
  logic [31:0] oe;
  wire [31:0] pin_in;
  modport peer(input out_data, oe, output pin_in);
  task automatic tick(); @(negedge clk); endtask
  task automatic sample_edge(); @(posedge clk); endtask

  task automatic idle();
    out_data='0; oe='0; 
  endtask
  task automatic transfer(
    input bit [31:0] data,
    input bit [31:0] mask,
    input bit [7:0] cycles,
    output logic [31:0] result);
    result='0;
    out_data=data; oe=mask; repeat(int'(cycles)+1) tick();
    result=pin_in;
  endtask
  clocking mon @(posedge clk);
    default input #1step;
    input rst_n, out_data, oe, pin_in;
  endclocking
  gpio_checker u_checker (.*);
  `include "gpio_block.svh"
endinterface
