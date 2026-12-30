// SPDX-License-Identifier: Apache-2.0
class gpio_block_seq extends uvm_sequence #(gpio_item);
  `uvm_object_utils(gpio_block_seq)
  gpio_cfg cfg;
  gpio_item last_item;
  rand int unsigned count;
  rand bit [31:0] payload[];
  constraint shape { payload.size()==count; }
  bit prepared;

  rand bit [31:0] enables,open_drain,rising,falling;
  rand int unsigned hold_ticks,stable_ticks;
  constraint legal {
    count inside {[1:32]}; hold_ticks inside {[1:128]}; stable_ticks inside {[1:16]};
  }

  function new(string name="gpio_block_seq");
    super.new(name);
  endfunction
  function void post_randomize();
    prepared=1;
  endfunction
  virtual function void configure_item(gpio_item q);
    q.opt_enable=enables; q.opt_open_drain=open_drain; q.opt_rising=rising;
    q.opt_falling=falling; q.opt_hold_cycles=hold_ticks; q.opt_stable_cycles=stable_ticks;
  endfunction
  virtual task body();
    gpio_item q;
    if(!uvm_config_db #(gpio_cfg)::get(get_sequencer(),"","cfg",cfg))
      `uvm_fatal("GPIO_SEQ","Missing sequencer configuration")
    if(!prepared) begin
      if(!this.randomize()) `uvm_fatal("GPIO_SEQ","Inconsistent constraints")
    end
    prepared=0;
    q=gpio_item::type_id::create("block");
    start_item(q);
    q.extended_mode=1;
    foreach(payload[k]) q.words.push_back(payload[k]);
    configure_item(q);
    finish_item(q);
    last_item=q;
  endtask
endclass

class gpio_drive_seq extends gpio_block_seq;
  `uvm_object_utils(gpio_drive_seq)
  constraint variant { enables!=0; open_drain==0; }
  function new(string name="gpio_drive_seq");
    super.new(name);
  endfunction
endclass

class gpio_open_drain_seq extends gpio_block_seq;
  `uvm_object_utils(gpio_open_drain_seq)
  constraint variant { enables!=0; open_drain==enables; }
  function new(string name="gpio_open_drain_seq");
    super.new(name);
  endfunction
endclass

class gpio_sample_seq extends gpio_block_seq;
  `uvm_object_utils(gpio_sample_seq)
  constraint variant { enables==0; }
  function new(string name="gpio_sample_seq");
    super.new(name);
  endfunction
endclass

class gpio_debounce_seq extends gpio_block_seq;
  `uvm_object_utils(gpio_debounce_seq)
  constraint variant { stable_ticks>1; }
  function new(string name="gpio_debounce_seq");
    super.new(name);
  endfunction
endclass

class gpio_error_seq extends uvm_sequence #(gpio_item);
  `uvm_object_utils(gpio_error_seq)
  gpio_item last_item;
  function new(string name="gpio_error_seq");
    super.new(name);
  endfunction
  virtual task body();
    last_item=gpio_item::type_id::create("fault");
    start_item(last_item);
    last_item.inj=gpio_item::UNKNOWN_ENABLE;
    last_item.exp_chk_id=gpio_chk_pkg::CHECK_ID;
    finish_item(last_item);
  endtask
endclass
