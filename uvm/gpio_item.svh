class gpio_item extends uvm_sequence_item;
  `uvm_object_utils(gpio_item)
  rand bit [31:0] data;
  rand bit [31:0] mask;
  rand bit [7:0] cycles;
  logic [31:0] result;
  bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_enable = '1;
  int unsigned opt_open_drain = 0;
  int unsigned opt_hold_cycles = 1;
  int unsigned opt_stable_cycles = 1;
  int unsigned opt_rising = '1;
  int unsigned opt_falling = '1;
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
