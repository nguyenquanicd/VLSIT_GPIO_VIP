// SPDX-License-Identifier: Apache-2.0
class gpio_typed_responder #(int N=32) extends uvm_component;
  typedef gpio_typed_responder #(N) self_t;
  typedef virtual gpio_responder_if #(N) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(gpio_responder_pkg::packet) observed,outcomes;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    observed=new("observed",this); outcomes=new("outcomes",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing gpio_responder_if")
  endfunction
  task post(gpio_responder_pkg::packet response);
    gpio_responder_pkg::packet snapshot;
    if(response==null) `uvm_fatal("REPLY","Null policy packet")
    snapshot=new response;
    vif.replies.put(snapshot);
  endtask
  function bit reply_to(gpio_responder_pkg::packet request,response);
    return vif.reply_to(request,response);
  endfunction
  task run_phase(uvm_phase phase);
    gpio_responder_pkg::packet p;
    fork
      vif.serve();
      forever begin
        gpio_responder_pkg::packet result;
        vif.outcomes.get(result);
        outcomes.write(result);
      end
      forever begin
        vif.requests.get(p);
        observed.write(p);
      end
    join
  endtask
endclass

// Keep the original factory name and default virtual interface type.
class gpio_responder extends gpio_typed_responder #();
  `uvm_component_utils(gpio_responder)
  function new(string name,uvm_component parent);
    super.new(name,parent);
  endfunction
endclass

// This observer owns no drivers and consumes no policy requests.
class gpio_pad_monitor #(int N=32) extends uvm_component;
  typedef gpio_pad_monitor #(N) self_t;
  typedef virtual gpio_responder_if #(N) vif_t;
  `uvm_component_param_utils(self_t)
  vif_t vif;
  uvm_analysis_port #(gpio_responder_pkg::packet) transitions;
  function new(string name,uvm_component parent);
    super.new(name,parent);
    transitions=new("transitions",this);
  endfunction
  function void build_phase(uvm_phase phase);
    super.build_phase(phase);
    if(!uvm_config_db #(vif_t)::get(this,"","vif",vif))
      `uvm_fatal("VIF","Missing GPIO pad interface")
  endfunction
  task run_phase(uvm_phase phase);
    gpio_filter_pkg::pin_filter #(N) f;
    logic [N-1:0] prior;
    bit [N-1:0] qualified;
    bit first;
    forever begin
      @(posedge vif.clk or negedge vif.rst_n);
      if(vif.rst_n!==1) begin f=null; continue; end
      first=f==null;
      if(first) f=vif.make_filter();
      prior=f.accepted; qualified=f.qualified;
      if(vif.continuous_capture && !vif.independent_pins)
        f.sample_vector(vif.pads,vif.stable_clocks,vif.vector_group());
      else f.sample(vif.pads,vif.stable_clocks);
      if(first || prior!==f.accepted || qualified!=f.qualified)
        transitions.write(vif.pin_record(f,f.rose,f.fell));
    end
  endtask
endclass
