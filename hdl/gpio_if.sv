// SPDX-License-Identifier: Apache-2.0
package gpio_filter_pkg;
  timeunit 1ns; timeprecision 1ps;
  class pin_filter #(int N=32);
    int unsigned rise_ticks[N],fall_ticks[N],streak[N];
    logic [N-1:0] accepted,candidate;
    bit [N-1:0] rose,fell,unknown_seen,qualified;
    function new(input logic [N-1:0] initial_value);
      accepted=initial_value; candidate=initial_value;
      vector_streak=0;
      foreach(streak[k]) begin
        streak[k]=0;
        unknown_seen[k]=$isunknown(initial_value[k]);
      end
    endfunction
    int unsigned vector_streak;
    typedef pin_filter #(N) self_t;
    self_t group_filters[$];
    bit [N-1:0] group_masks[$],independent_mask;

    function void configure_groups(input bit [N-1:0] masks[$],input bit [N-1:0] standalone='0);
      group_masks=masks;
      independent_mask=standalone;
      group_filters.delete();
      foreach(masks[i]) begin
        self_t child;
        child=new(accepted);
        child.rise_ticks=rise_ticks; child.fall_ticks=fall_ticks;
        group_filters.push_back(child);
      end
    endfunction

    function void sample_groups(input logic [N-1:0] raw,input int unsigned fallback);
      sample_selected(raw,fallback,independent_mask);
      foreach(group_filters[i]) begin
        self_t child;
        bit [N-1:0] mask;
        child=group_filters[i]; mask=group_masks[i];
        child.sample_vector(raw,fallback,mask);
        foreach(streak[k]) if(mask[k]) accepted[k]=child.accepted[k];
        rose|=child.rose;
        fell|=child.fell;
        qualified|=child.qualified;
        unknown_seen|=child.unknown_seen & mask;
        child.unknown_seen=0;
      end
    endfunction
    function void sample_vector(input logic [N-1:0] raw,input int unsigned fallback,
                                input bit [N-1:0] selected);
      int unsigned limit;
      bit invalid;
      limit=fallback?fallback:1;
      invalid=0; rose=0; fell=0; qualified=0;
      foreach(streak[k]) begin
        if(!selected[k]) accepted[k]=raw[k];
        else if($isunknown(raw[k])) begin
          accepted[k]=raw[k]; unknown_seen[k]=1; invalid=1;
        end else if(raw[k] && rise_ticks[k]>limit) limit=rise_ticks[k];
        else if(!raw[k] && fall_ticks[k]>limit) limit=fall_ticks[k];
      end
      if(invalid) begin vector_streak=0; return; end
      if(!vector_streak || (raw & selected)!==(candidate & selected)) begin
        candidate=raw; vector_streak=1;
      end else if(vector_streak<limit) vector_streak++;
      if(vector_streak<limit) return;
      qualified=selected;
      foreach(streak[k]) if(selected[k]) begin
        rose[k]=accepted[k]===0 && raw[k]===1;
        fell[k]=accepted[k]===1 && raw[k]===0;
        accepted[k]=raw[k];
      end
    endfunction
    function void sample(input logic [N-1:0] raw,input int unsigned fallback);
      sample_selected(raw,fallback,'1);
    endfunction

    function void sample_selected(input logic [N-1:0] raw,input int unsigned fallback,
                                  input bit [N-1:0] selected);
      rose=0; fell=0; qualified=0;
      foreach(streak[k]) begin
        int unsigned limit;
        if(!selected[k]) begin accepted[k]=raw[k]; continue; end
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
