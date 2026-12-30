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
