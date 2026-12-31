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


class gpio_pin_program_cmd extends gpio_service_item;
  `uvm_object_utils(gpio_pin_program_cmd)
  logic [31:0] p_drives[$]; // input
  logic [31:0] p_masks[$]; // input
  logic [31:0] p_drain[$]; // input
  logic [31:0] p_watch[$]; // input
  logic [31:0] p_expected[$]; // input
  int unsigned p_ticks[$]; // input
  logic [31:0] p_edges[$];
  bit p_latch[$];
  int unsigned p_pin_stable[$],p_min_qualified[$];
  int unsigned p_stable[$]; // input
  int unsigned p_budget; // input
  bit p_release_last=1; // input
  logic [31:0] p_samples[$]; // output
  logic [31:0] p_differences[$]; // output
  logic [31:0] p_drive_faults[$]; // output
  int unsigned p_durations[$]; // output
  int unsigned p_completed; // output
  int unsigned p_elapsed; // output
  int unsigned p_status; // output
  function new(string name="gpio_pin_program_cmd");
    super.new(name);
  endfunction
  virtual function void do_copy(uvm_object rhs);
    gpio_pin_program_cmd src;
    if(!$cast(src,rhs) || src==null) `uvm_fatal("COPY","Unexpected service item")
    super.do_copy(rhs);
    p_drives=src.p_drives;
    p_masks=src.p_masks;
    p_drain=src.p_drain;
    p_watch=src.p_watch;
    p_expected=src.p_expected;
    p_ticks=src.p_ticks;
    p_edges=src.p_edges; p_latch=src.p_latch;
    p_pin_stable=src.p_pin_stable;
    p_min_qualified=src.p_min_qualified;
    p_stable=src.p_stable;
    p_budget=src.p_budget;
    p_release_last=src.p_release_last;
    p_samples=src.p_samples;
    p_differences=src.p_differences;
    p_drive_faults=src.p_drive_faults;
    p_durations=src.p_durations;
    p_completed=src.p_completed;
    p_elapsed=src.p_elapsed;
    p_status=src.p_status;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    gpio_pin_program_cmd other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(p_drives!==other.p_drives) return 0;
    if(p_masks!==other.p_masks) return 0;
    if(p_drain!==other.p_drain) return 0;
    if(p_watch!==other.p_watch) return 0;
    if(p_expected!==other.p_expected) return 0;
    if(p_ticks!==other.p_ticks) return 0;
    if(p_edges!==other.p_edges || p_latch!==other.p_latch ||
       p_pin_stable!==other.p_pin_stable || p_min_qualified!==other.p_min_qualified) return 0;
    if(p_stable!==other.p_stable) return 0;
    if(p_budget!==other.p_budget) return 0;
    if(p_release_last!==other.p_release_last) return 0;
    if(p_samples!==other.p_samples) return 0;
    if(p_differences!==other.p_differences) return 0;
    if(p_drive_faults!==other.p_drive_faults) return 0;
    if(p_durations!==other.p_durations) return 0;
    if(p_completed!==other.p_completed) return 0;
    if(p_elapsed!==other.p_elapsed) return 0;
    if(p_status!==other.p_status) return 0;
    return super.do_compare(rhs,comparer);
  endfunction
  virtual task execute(virtual gpio_if bus);
    bus.pin_program(p_drives,
      p_masks,
      p_drain,
      p_watch,
      p_expected,
      p_ticks,
      p_stable,
      p_budget,
      p_release_last,
      p_samples,
      p_differences,
      p_drive_faults,
      p_durations,
      p_completed,
      p_elapsed,
      p_status,p_edges,p_latch,p_pin_stable,p_min_qualified);
    status=p_status;
  endtask
endclass
typedef gpio_service_seq #(gpio_pin_program_cmd) gpio_pin_program_seq;

class gpio_phase_driver #(int N=32) extends uvm_driver #(gpio_item);
  typedef gpio_phase_driver #(N) self_t;
  typedef virtual gpio_phase_if #(N) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t bus;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",bus))
      `uvm_fatal("VIF","Missing gpio_phase_if")
  endfunction
  task run_phase(uvm_phase phase);
    gpio_pin_program_cmd item;
    bus.idle();
    forever begin
      seq_item_port.get_next_item(req);
      if(!$cast(item,req)) `uvm_fatal("TYPE","Expected gpio_pin_program_cmd")
      item.started=$time;
      bus.pin_program(item.p_drives,
                      item.p_masks,
                      item.p_drain,
                      item.p_watch,
                      item.p_expected,
                      item.p_ticks,
                      item.p_stable,
                      item.p_budget,
                      item.p_release_last,
                      item.p_samples,
                      item.p_differences,
                      item.p_drive_faults,
                      item.p_durations,
                      item.p_completed,
                      item.p_elapsed,
                      item.p_status,item.p_edges,item.p_latch,item.p_pin_stable,item.p_min_qualified);
      item.status=item.p_status;
      item.aborted=item.status==6;
      case(item.status)
        0: item.completion=gpio_item::OK;
        4: item.completion=gpio_item::TIMEOUT;
        6: item.completion=gpio_item::ABORTED_BY_RESET;
        default: item.completion=gpio_item::ERROR;
      endcase
      item.finished=$time;
      seq_item_port.item_done();
    end
  endtask
endclass

class gpio_phase_agent #(int N=32) extends uvm_agent;
  typedef gpio_phase_agent #(N) self_t;
  `uvm_component_param_utils(self_t)
  uvm_sequencer #(gpio_item) sequencer;
  gpio_phase_driver #(N) driver;
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(get_is_active()==UVM_ACTIVE) begin
      sequencer=uvm_sequencer#(gpio_item)::type_id::create("sequencer",this);
      driver=gpio_phase_driver#(N)::type_id::create("driver",this);
    end
  endfunction
  function void connect_phase(uvm_phase phase);
    super.connect_phase(phase);
    if(driver!=null) driver.seq_item_port.connect(sequencer.seq_item_export);
  endfunction
endclass
