class gpio_coverage extends uvm_subscriber #(gpio_sample);
  `uvm_component_utils(gpio_coverage)
  covergroup pin_cg with function sample(logic drive_bit, logic sense_bit);
    option.per_instance=1;
    drive_cp: coverpoint drive_bit;
    sense_cp: coverpoint sense_bit;
    pair: cross drive_cp,sense_cp;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent); pin_cg=new;
  endfunction
  function void write(gpio_sample t);
    pin_cg.sample(t.out_data[0],t.pin_in[0]);
  endfunction
endclass

class gpio_transfer_coverage extends uvm_subscriber #(gpio_transfer);
  `uvm_component_utils(gpio_transfer_coverage)
  typedef gpio_transfer item_t;
  // COV-GPIO-OUTCOME
  covergroup outcomes with function sample(bit aborted,bit malformed);
    option.per_instance=1;
    reset_abort: coverpoint aborted;
    invalid_frame: coverpoint malformed;
  endgroup
  // COV-GPIO-MODES
  covergroup modes with function sample(item_t x,int unsigned n);
    option.per_instance=1;
    span: coverpoint n {
      bins zero={0}; bins single={1}; bins short_block={[2:4]};
      bins medium_block={[5:16]}; bins long_block={[17:$]};
    }
    cp_enable: coverpoint $countones(x.enable) { option.auto_bin_max=16; }
    cp_rising: coverpoint $countones(x.rising) { option.auto_bin_max=16; }
    cp_falling: coverpoint $countones(x.falling) { option.auto_bin_max=16; }
    cp_unknown: coverpoint $countones(x.unknown) { option.auto_bin_max=16; }
    by_length: cross cp_enable,span;
    by_rising: cross cp_enable,cp_rising;
    by_falling: cross cp_enable,cp_falling;
    by_unknown: cross cp_enable,cp_unknown;
  endgroup
  function new(string name,uvm_component parent);
    super.new(name,parent);
    outcomes=new();
    modes=new();
  endfunction
  virtual function void write(item_t t);
    outcomes.sample(t.aborted_by_reset,t.malformed);
    if(t.aborted_by_reset || t.malformed) return;
    modes.sample(t,t.words.size());
  endfunction
endclass
