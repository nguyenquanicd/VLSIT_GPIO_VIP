module gpio_item_test;
  timeunit 1ns; timeprecision 1ps;
  import gpio_vip_pkg::*;
  initial begin
    gpio_item item;
    item=new();
    if ({item.data, item.mask, item.cycles} !== 72'd2199023255296)
      $fatal(1,"Default request changed");
  end
endmodule
