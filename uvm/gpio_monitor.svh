class gpio_monitor extends uvm_monitor;
  `uvm_component_utils(gpio_monitor)
  gpio_cfg cfg;
  uvm_analysis_port #(gpio_sample) samples;
  function new(string name,uvm_component parent);
    super.new(name,parent); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    gpio_sample pkt;
    forever begin
      @(cfg.vif.mon);
      if(cfg.vif.mon.rst_n!==1) continue;
      pkt=gpio_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.out_data=cfg.vif.mon.out_data;
      pkt.oe=cfg.vif.mon.oe;
      pkt.pin_in=cfg.vif.mon.pin_in;
      samples.write(pkt);
    end
  endtask
endclass
