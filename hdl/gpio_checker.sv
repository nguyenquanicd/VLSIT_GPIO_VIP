interface gpio_checker(
  input logic clk,
  input logic rst_n,
  input logic [31:0] out_data,
  input logic [31:0] oe,
  input logic [31:0] pin_in
);
  timeunit 1ns; timeprecision 1ps;
  a_gpio_001: assert property (@(posedge clk) disable iff (rst_n!==1'b1)
    !$isunknown(oe)) else $error(gpio_chk_pkg::CHECK_ID);
  c_gpio_activity: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
    1);
  c_gpio_fault_condition: cover property (@(posedge clk) disable iff (rst_n!==1'b1)
     (1));
 endinterface
