class gpio_cfg extends uvm_object;
  `uvm_object_utils(gpio_cfg)
  virtual gpio_if vif;
  uvm_active_passive_enum mode=UVM_PASSIVE;
  int unsigned monitor_stable_ticks=1;
  int unsigned monitor_rise_ticks[32],monitor_fall_ticks[32];
  int unsigned max_cycles=200000;
  int unsigned drain_time_ns=0,decode_limit=200000;
  bit trace_en=0,en_monitor_ap=1,en_cov=1;
  virtual function void validate();
    if(vif==null || !max_cycles || !(mode inside {UVM_ACTIVE,UVM_PASSIVE}))
      `uvm_fatal("GPIO_VIP_CFG","Invalid interface, mode, watchdog or decoder format")
  endfunction
  function new(string name="gpio_cfg"); super.new(name); endfunction
endclass
