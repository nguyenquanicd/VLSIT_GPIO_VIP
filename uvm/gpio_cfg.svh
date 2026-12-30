class gpio_cfg extends uvm_object;
  `uvm_object_utils(gpio_cfg)
  virtual gpio_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned max_cycles=200000;
  function new(string name="gpio_cfg"); super.new(name); endfunction
endclass
