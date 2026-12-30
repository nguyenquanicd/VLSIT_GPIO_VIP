// SPDX-License-Identifier: Apache-2.0
// Commands execute in the active driver under its reset and timeout policy.
virtual class gpio_service_item extends gpio_item;
  function new(string name="gpio_service_item");
    super.new(name);
    extended_mode=1;
  endfunction
  pure virtual task execute(virtual gpio_if bus);
endclass

class gpio_service_seq #(type CMD=gpio_item) extends uvm_sequence #(gpio_item);
  typedef gpio_service_seq #(CMD) self_t;
  `uvm_object_param_utils(self_t)
  CMD command;
  function new(string name="gpio_service_seq");
    super.new(name);
    command=CMD::type_id::create("command");
  endfunction
  virtual task body();
    if(command==null) `uvm_fatal("SERVICE","Missing command")
    start_item(command);
    finish_item(command);
  endtask
endclass

class gpio_wait_edges_cmd extends gpio_service_item;
  `uvm_object_utils(gpio_wait_edges_cmd)
  logic [31:0] p_rise_mask; // input
  logic [31:0] p_fall_mask; // input
  int unsigned p_stable_ticks; // input
  int unsigned p_deadline; // input
  bit p_require_all; // input
  logic [31:0] p_rose; // output
  logic [31:0] p_fell; // output
  logic [31:0] p_unknown_seen; // output
  int unsigned p_elapsed; // output
  int unsigned p_status; // output
  function new(string name="gpio_wait_edges_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    gpio_wait_edges_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_rise_mask=src.p_rise_mask;
    p_fall_mask=src.p_fall_mask;
    p_stable_ticks=src.p_stable_ticks;
    p_deadline=src.p_deadline;
    p_require_all=src.p_require_all;
    p_rose=src.p_rose;
    p_fell=src.p_fell;
    p_unknown_seen=src.p_unknown_seen;
    p_elapsed=src.p_elapsed;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    gpio_wait_edges_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_rise_mask!==other.p_rise_mask) return 0;
    if(p_fall_mask!==other.p_fall_mask) return 0;
    if(p_stable_ticks!==other.p_stable_ticks) return 0;
    if(p_deadline!==other.p_deadline) return 0;
    if(p_require_all!==other.p_require_all) return 0;
    if(p_rose!==other.p_rose) return 0;
    if(p_fell!==other.p_fell) return 0;
    if(p_unknown_seen!==other.p_unknown_seen) return 0;
    if(p_elapsed!==other.p_elapsed) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual gpio_if bus);
    bus.wait_edges(p_rise_mask,
      p_fall_mask,
      p_stable_ticks,
      p_deadline,
      p_require_all,
      p_rose,
      p_fell,
      p_unknown_seen,
      p_elapsed,
      p_status);
    status=p_status;
  endtask
endclass
typedef gpio_service_seq #(gpio_wait_edges_cmd) gpio_wait_edges_seq;

// Keep a dependent series on one sequencer. Results are independent copies.
class gpio_chain_seq extends uvm_sequence #(gpio_item);
  `uvm_object_utils(gpio_chain_seq)
  gpio_item requests[$],results[$];
  bit stop_on_error=1;
  int first_error;
  function new(string name="gpio_chain_seq");
    super.new(name);
  endfunction
  virtual function void prepare_step(int unsigned index_in_chain,gpio_item q);
  endfunction
  virtual task body();
    gpio_item q;
    first_error=-1;
    results.delete();
    foreach(requests[i]) if(requests[i]==null) `uvm_fatal("CHAIN","Null request")
    if(!requests.size()) return;
    lock();
    foreach(requests[i]) begin
      if(!$cast(q,requests[i].clone()) || q==null)
        `uvm_fatal("CHAIN","Clone failed")
      prepare_step(i,q);
      start_item(q);
      finish_item(q);
      results.push_back(q);
      if(q.completion!=gpio_item::OK) begin
        if(first_error<0) first_error=i;
        if(stop_on_error || q.aborted) break;
      end
    end
    unlock();
  endtask
endclass

class gpio_wait_pins_cmd extends gpio_service_item;
  `uvm_object_utils(gpio_wait_pins_cmd)
  bit [31:0] p_rise_mask; // input
  bit [31:0] p_fall_mask; // input
  bit [31:0] p_level_mask; // input
  bit [31:0] p_level_value; // input
  int unsigned p_defaults_ticks; // input
  int unsigned p_high_ticks[$]; // input
  int unsigned p_low_ticks[$]; // input
  int unsigned p_deadline; // input
  bit p_require_all; // input
  bit [31:0] p_rose; // output
  bit [31:0] p_fell; // output
  bit [31:0] p_unknown_seen; // output
  logic [31:0] p_levels; // output
  int unsigned p_elapsed; // output
  int unsigned p_status; // output
  function new(string name="gpio_wait_pins_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    gpio_wait_pins_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_rise_mask=src.p_rise_mask;
    p_fall_mask=src.p_fall_mask;
    p_level_mask=src.p_level_mask;
    p_level_value=src.p_level_value;
    p_defaults_ticks=src.p_defaults_ticks;
    p_high_ticks=src.p_high_ticks;
    p_low_ticks=src.p_low_ticks;
    p_deadline=src.p_deadline;
    p_require_all=src.p_require_all;
    p_rose=src.p_rose;
    p_fell=src.p_fell;
    p_unknown_seen=src.p_unknown_seen;
    p_levels=src.p_levels;
    p_elapsed=src.p_elapsed;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    gpio_wait_pins_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_rise_mask!==other.p_rise_mask) return 0;
    if(p_fall_mask!==other.p_fall_mask) return 0;
    if(p_level_mask!==other.p_level_mask) return 0;
    if(p_level_value!==other.p_level_value) return 0;
    if(p_defaults_ticks!==other.p_defaults_ticks) return 0;
    if(p_high_ticks!==other.p_high_ticks) return 0;
    if(p_low_ticks!==other.p_low_ticks) return 0;
    if(p_deadline!==other.p_deadline) return 0;
    if(p_require_all!==other.p_require_all) return 0;
    if(p_rose!==other.p_rose) return 0;
    if(p_fell!==other.p_fell) return 0;
    if(p_unknown_seen!==other.p_unknown_seen) return 0;
    if(p_levels!==other.p_levels) return 0;
    if(p_elapsed!==other.p_elapsed) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual gpio_if bus);
    bus.wait_pins(p_rise_mask,
      p_fall_mask,
      p_level_mask,
      p_level_value,
      p_defaults_ticks,
      p_high_ticks,
      p_low_ticks,
      p_deadline,
      p_require_all,
      p_rose,
      p_fell,
      p_unknown_seen,
      p_levels,
      p_elapsed,
      p_status);
    status=p_status;
  endtask
endclass
typedef gpio_service_seq #(gpio_wait_pins_cmd) gpio_wait_pins_seq;
