// SPDX-License-Identifier: Apache-2.0
package gpio_responder_pkg;
  timeunit 1ns; timeprecision 1ps;
  class packet;
    bit [63:0] address;
    bit [31:0] id,meta,code;
    bit write;
    int unsigned delay_cycles,count;
    logic [31:0] data[$],mask[$],side[$];
    function logic [31:0] word(int unsigned i);
      return i<data.size()?data[i]:0;
    endfunction
    function logic [31:0] strobe(int unsigned i);
      return i<mask.size()?mask[i]:'1;
    endfunction
    function logic [31:0] aux(int unsigned i);
      return i<side.size()?side[i]:0;
    endfunction
  endclass
endpackage

interface gpio_responder_if #(parameter int N=32) (
  input logic clk,rst_n,
  inout wire [N-1:0] pads
);
  timeunit 1ns; timeprecision 1ps;
  import gpio_responder_pkg::*;
  mailbox #(packet) requests=new();
  mailbox #(packet) replies=new();
  bit blocking_reply=0;
  bit running=0;
  int unsigned reset_epoch=0;
  task automatic next_reply(output packet p);
    if(blocking_reply) replies.get(p);
    else if(!replies.try_get(p)) p=new();
  endtask

  logic [N-1:0] value,oe;
  bit [N-1:0] rise_mask,fall_mask;
  int unsigned stable_clocks=1;
  initial if(N<=0) $fatal(1,"Pad count");
  bit [N-1:0] pull_up,pull_down,open_drain,trigger_mask,trigger_value;
  for(genvar i=0;i<N;i++) begin : pad
    assign pads[i]=oe[i]?value[i]:1'bz;
    assign (weak1,weak0) pads[i]=pull_up[i]?1'b1:1'bz;
    assign (weak1,weak0) pads[i]=pull_down[i]?1'b0:1'bz;
  end

  task automatic idle();
    oe=0; value=0;
  endtask

  task automatic respond();
    packet q,r;
    logic [N-1:0] previous,sample,edges;
    int unsigned stable;
    previous=pads; stable=0; edges=0;
    forever begin
      @(posedge clk); sample=pads;
      if(!stable) edges=(~previous & sample & rise_mask)|(previous & ~sample & fall_mask);
      if((sample & trigger_mask)!==(trigger_value & trigger_mask) ||
         ((rise_mask | fall_mask)!=0 && (|edges)!==1)) stable=0;
      else if(!stable || sample===previous) stable++;
      else stable=0;
      previous=sample;
      if(stable && stable>=stable_clocks) break;
    end
    q=new(); q.count=N;
    for(int k=0;k<N;k+=32) begin
      q.data.push_back(sample>>k); q.side.push_back(edges>>k);
    end
    requests.put(q); next_reply(r);
    repeat(r.delay_cycles) @(posedge clk);
    @(negedge clk); value=0; oe=0;
    for(int k=0;k<N;k+=32) begin
      value|=N'(r.word(k/32))<<k; oe|=N'(r.strobe(k/32))<<k;
    end
    oe&=~(open_drain & value);
    repeat(r.count?r.count:1) @(posedge clk);
    @(negedge clk); oe=0;
  endtask

  task automatic serve();
    if(running) $fatal(1,"Responder already active");
    running=1;
    idle();
    forever begin
      wait(rst_n===1);
      fork
        begin forever respond(); end
        wait(rst_n!==1);
      join_any
      disable fork;
      idle();
      reset_epoch++;
    end
  endtask
endinterface
