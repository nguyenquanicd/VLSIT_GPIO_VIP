class gpio_item extends uvm_sequence_item;
  `uvm_object_utils(gpio_item)
  rand bit [31:0] data;
  rand bit [31:0] mask;
  rand bit [7:0] cycles;
  logic [31:0] result;
  bit aborted;
  function new(string name="gpio_item");
    super.new(name);
    mask='1; data=1;
  endfunction
endclass

class gpio_sample extends uvm_sequence_item;
  `uvm_object_utils(gpio_sample)
  logic [31:0] out_data;
  logic [31:0] oe;
  logic [31:0] pin_in;
  time stamp;
  function new(string name="gpio_sample"); super.new(name); endfunction
endclass
