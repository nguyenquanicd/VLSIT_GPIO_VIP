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

  // Opt in before releasing reset. These checks assume connected pins.
  bit strict_pins=0;
  a_gpio_drive: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (|oe) |-> (!$isunknown(out_data & oe))) else $error("GPIO_PIN_DRIVE");
  c_gpio_drive_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (|oe));
  a_gpio_resolved: assert property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (|oe) |-> (!$isunknown(pin_in & oe) && ((pin_in ^ out_data) & oe)==0)) else $error("GPIO_PIN_RESOLVED");
  c_gpio_resolved_trigger: cover property (@(posedge clk) disable iff (rst_n!==1'b1 || !strict_pins)
    (|oe));
endinterface
