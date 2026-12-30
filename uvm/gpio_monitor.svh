// SPDX-License-Identifier: Apache-2.0
// New object per observation. No dependency on the driver or sequence item.
class gpio_transfer extends uvm_sequence_item;
  time started,finished;
  bit aborted_by_reset,malformed;
  longint unsigned start_cycle;
  logic [31:0] words[$];
  logic [31:0] drive;
  logic [31:0] enable;
  logic [31:0] changed;
  logic [31:0] rising;
  logic [31:0] falling;
  logic [31:0] unknown;
  string reason;
  `uvm_object_utils(gpio_transfer)
  virtual function void do_copy(uvm_object rhs);
    gpio_transfer source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    started=source.started;
    finished=source.finished;
    aborted_by_reset=source.aborted_by_reset;
    malformed=source.malformed;
    start_cycle=source.start_cycle;
    words=source.words;
    drive=source.drive;
    enable=source.enable;
    changed=source.changed;
    rising=source.rising;
    falling=source.falling;
    unknown=source.unknown;
    reason=source.reason;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    gpio_transfer other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(words!==other.words) return 0;
    if(drive!==other.drive) return 0;
    if(enable!==other.enable) return 0;
    if(changed!==other.changed) return 0;
    if(rising!==other.rising) return 0;
    if(falling!==other.falling) return 0;
    if(unknown!==other.unknown) return 0;
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="gpio_transfer";
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    text={text,$sformatf(" aborted_by_reset=%0h",aborted_by_reset)};
    text={text,$sformatf(" malformed=%0h",malformed)};
    text={text,$sformatf(" start_cycle=%0h",start_cycle)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    text={text,$sformatf(" drive=%0h",drive)};
    text={text,$sformatf(" enable=%0h",enable)};
    text={text,$sformatf(" changed=%0h",changed)};
    text={text,$sformatf(" rising=%0h",rising)};
    text={text,$sformatf(" falling=%0h",falling)};
    text={text,$sformatf(" unknown=%0h",unknown)};
    text={text," ",reason};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
    recorder.record_field("aborted_by_reset",aborted_by_reset,$bits(aborted_by_reset),UVM_HEX);
    recorder.record_field("malformed",malformed,$bits(malformed),UVM_HEX);
    recorder.record_field("start_cycle",start_cycle,$bits(start_cycle),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    recorder.record_field("drive",drive,$bits(drive),UVM_HEX);
    recorder.record_field("enable",enable,$bits(enable),UVM_HEX);
    recorder.record_field("changed",changed,$bits(changed),UVM_HEX);
    recorder.record_field("rising",rising,$bits(rising),UVM_HEX);
    recorder.record_field("falling",falling,$bits(falling),UVM_HEX);
    recorder.record_field("unknown",unknown,$bits(unknown),UVM_HEX);
    recorder.record_string("reason",reason);
  endfunction
  function new(string name="gpio_transfer");
    super.new(name); started=$time;
  endfunction
endclass

class gpio_monitor extends uvm_monitor;
  `uvm_component_utils(gpio_monitor)
  gpio_cfg cfg;
  uvm_analysis_port #(gpio_sample) samples;
  typedef gpio_transfer transfer_t;
  uvm_analysis_port #(transfer_t) transfers,internal_ap;
  uvm_analysis_port #(int unsigned) outstanding_ap;
  bit in_reset=1;
  int unsigned outstanding;
  longint unsigned cycle_count;
  protected transfer_t active_items[$];
  protected uvm_phase current_phase;
  function transfer_t begin_transfer(string label);
    transfer_t item;
    item=transfer_t::type_id::create(label);
    item.start_cycle=cycle_count;
    if(!outstanding) current_phase.raise_objection(this,"receiving");
    active_items.push_back(item);
    outstanding=active_items.size(); outstanding_ap.write(outstanding);
    return item;
  endfunction
  virtual function void post_observe(transfer_t item);
  endfunction
  function void publish(transfer_t item);
    int index;
    index=-1;
    foreach(active_items[j]) if(active_items[j]==item) begin index=j; break; end
    if(index<0) return;
    active_items.delete(index);
    item.finished=$time; outstanding=active_items.size();
    if(item.aborted_by_reset) item.reason="reset";
    else if(item.malformed && !item.reason.len()) item.reason="framing";
    internal_ap.write(item);
    post_observe(item);
    if(cfg.trace_en) `uvm_info("OBSERVED",item.convert2string(),UVM_MEDIUM)
    if(cfg.en_monitor_ap) transfers.write(item);
    outstanding_ap.write(outstanding);
    if(!outstanding) current_phase.drop_objection(this,"received");
  endfunction
  function void terminate_partial(bit reset,string reason="framing");
    while(active_items.size()) begin
      transfer_t partial;
      partial=active_items[0]; partial.aborted_by_reset=reset; partial.malformed=!reset; partial.reason=reason;
      publish(partial);
    end
    flush_decoder();
  endfunction
  function new(string name,uvm_component parent);
    super.new(name,parent); transfers=new("transfers",this);
    internal_ap=new("internal_ap",this);
    outstanding_ap=new("outstanding_ap",this); samples=new("samples",this);
  endfunction
  task run_phase(uvm_phase phase);
    gpio_sample pkt;
    current_phase=phase;
    if(cfg.drain_time_ns) phase.phase_done.set_drain_time(this,cfg.drain_time_ns*1ns);
    flush_decoder();
    forever begin
      @(cfg.vif.mon);
      cycle_count++;
      if(cfg.vif.mon.rst_n!==1) begin
        if(!in_reset) terminate_partial(1);
        in_reset=1; continue;
      end
      in_reset=0;
      if(cfg.decode_limit && active_items.size() &&
         cycle_count-active_items[0].start_cycle>=cfg.decode_limit)
        terminate_partial(0,"timeout");
      pkt=gpio_sample::type_id::create("pkt");
      pkt.stamp=$time;
      pkt.out_data=cfg.vif.mon.out_data;
      pkt.oe=cfg.vif.mon.oe;
      pkt.pin_in=cfg.vif.mon.pin_in;
      decode_step(pkt);
      samples.write(pkt);
    end
  endtask

  gpio_sample previous;
  int unsigned streak[32];
  logic [31:0] candidate;
  function void flush_decoder();
    previous=null; candidate=0; foreach(streak[k]) streak[k]=0;
  endfunction

  function void decode_step(gpio_sample p);

    transfer_t item;
    logic [31:0] sampled;
    sampled=p.pin_in;
    if(previous!=null && cfg.monitor_stable_ticks>1) begin
      foreach(streak[k]) begin
        if($isunknown(p.pin_in[k]) || p.pin_in[k]===previous.pin_in[k]) streak[k]=0;
        else begin
          if(!streak[k] || candidate[k]!==p.pin_in[k]) begin
            streak[k]=1; candidate[k]=p.pin_in[k];
          end else streak[k]++;
          if(streak[k]<cfg.monitor_stable_ticks) sampled[k]=previous.pin_in[k];
        end
      end
    end
    if(previous==null || sampled!==previous.pin_in || p.oe!==previous.oe ||
       p.out_data!==previous.out_data) begin
      item=begin_transfer("transition");
      item.words.push_back(sampled); item.drive=p.out_data; item.enable=p.oe;
      for(int k=0;k<32;k++) begin
        item.unknown[k]=$isunknown(sampled[k]);
        item.changed[k]=previous==null || previous.pin_in[k]!==sampled[k];
        item.rising[k]=previous!=null && previous.pin_in[k]===0 && sampled[k]===1;
        item.falling[k]=previous!=null && previous.pin_in[k]===1 && sampled[k]===0;
      end
      publish(item);
    end
    if(previous==null) previous=new("history");
    previous.pin_in=sampled; previous.oe=p.oe; previous.out_data=p.out_data;
  endfunction
endclass
