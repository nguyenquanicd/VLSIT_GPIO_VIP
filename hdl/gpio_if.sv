// SPDX-License-Identifier: Apache-2.0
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
