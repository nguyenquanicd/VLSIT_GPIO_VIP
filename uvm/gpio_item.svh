class gpio_item extends uvm_sequence_item;
  `uvm_object_utils(gpio_item)
  rand bit [31:0] data;
  rand bit [31:0] mask;
  rand bit [7:0] cycles;
  logic [31:0] result;
  typedef enum {NO_FAULT,UNKNOWN_ENABLE} injection_e;
   injection_e inj=NO_FAULT;
   string exp_chk_id;
   bit aborted;
  bit extended_mode;
  logic [31:0] words[$], masks[$], responses[$];
  int unsigned status;
  int unsigned opt_enable = '1;
  int unsigned opt_open_drain = 0;
  int unsigned opt_hold_cycles = 1;
  int unsigned opt_stable_cycles = 1;
  int unsigned opt_rising = '1;
  int unsigned opt_falling = '1;
  typedef enum {OK,ERROR,ABORTED_BY_RESET,TIMEOUT} completion_e;
  completion_e completion;
  time started,finished;
  virtual function void do_copy(uvm_object rhs);
    gpio_item source;
    if(!$cast(source,rhs) || source==null) begin
      `uvm_fatal("COPY","Unexpected transaction type")
      return;
    end
    super.do_copy(rhs);
    inj=source.inj; exp_chk_id=source.exp_chk_id;
    data=source.data;
    mask=source.mask;
    cycles=source.cycles;
    result=source.result;
    aborted=source.aborted;
    extended_mode=source.extended_mode;
    words=source.words;
    masks=source.masks;
    responses=source.responses;
    status=source.status;
    opt_enable=source.opt_enable;
    opt_open_drain=source.opt_open_drain;
    opt_hold_cycles=source.opt_hold_cycles;
    opt_stable_cycles=source.opt_stable_cycles;
    opt_rising=source.opt_rising;
    opt_falling=source.opt_falling;
    completion=source.completion;
    started=source.started;
    finished=source.finished;
  endfunction
  virtual function bit do_compare(uvm_object rhs,uvm_comparer comparer);
    gpio_item other;
    if(!$cast(other,rhs) || other==null) return 0;
    if(extended_mode!=other.extended_mode) return 0;
    if(extended_mode) begin
      if(words!==other.words) return 0;
      if(masks!==other.masks) return 0;
      if(responses!==other.responses) return 0;
      if(opt_enable!==other.opt_enable) return 0;
      if(opt_open_drain!==other.opt_open_drain) return 0;
      if(opt_hold_cycles!==other.opt_hold_cycles) return 0;
      if(opt_stable_cycles!==other.opt_stable_cycles) return 0;
      if(opt_rising!==other.opt_rising) return 0;
      if(opt_falling!==other.opt_falling) return 0;
    end else begin
      if(data!==other.data) return 0;
      if(mask!==other.mask) return 0;
      if(cycles!==other.cycles) return 0;
      if(result!==other.result) return 0;
    end
    return 1;
  endfunction
  virtual function string convert2string();
    string text; text="gpio_item";
    text={text,$sformatf(" data=%0h",data)};
    text={text,$sformatf(" mask=%0h",mask)};
    text={text,$sformatf(" cycles=%0h",cycles)};
    text={text,$sformatf(" result=%0h",result)};
    text={text,$sformatf(" aborted=%0h",aborted)};
    text={text,$sformatf(" extended_mode=%0h",extended_mode)};
    foreach(words[i]) text={text,$sformatf(" words[%0d]=%0h",i,words[i])};
    foreach(masks[i]) text={text,$sformatf(" masks[%0d]=%0h",i,masks[i])};
    foreach(responses[i]) text={text,$sformatf(" responses[%0d]=%0h",i,responses[i])};
    text={text,$sformatf(" status=%0h",status)};
    text={text,$sformatf(" opt_enable=%0h",opt_enable)};
    text={text,$sformatf(" opt_open_drain=%0h",opt_open_drain)};
    text={text,$sformatf(" opt_hold_cycles=%0h",opt_hold_cycles)};
    text={text,$sformatf(" opt_stable_cycles=%0h",opt_stable_cycles)};
    text={text,$sformatf(" opt_rising=%0h",opt_rising)};
    text={text,$sformatf(" opt_falling=%0h",opt_falling)};
    text={text,$sformatf(" completion=%0h",completion)};
    text={text,$sformatf(" started=%0h",started)};
    text={text,$sformatf(" finished=%0h",finished)};
    return text;
  endfunction
  virtual function void do_record(uvm_recorder recorder);
    super.do_record(recorder);
    recorder.record_field("data",data,$bits(data),UVM_HEX);
    recorder.record_field("mask",mask,$bits(mask),UVM_HEX);
    recorder.record_field("cycles",cycles,$bits(cycles),UVM_HEX);
    recorder.record_field("result",result,$bits(result),UVM_HEX);
    recorder.record_field("aborted",aborted,$bits(aborted),UVM_HEX);
    recorder.record_field("extended_mode",extended_mode,$bits(extended_mode),UVM_HEX);
    foreach(words[i]) recorder.record_field($sformatf("words[%0d]",i),words[i],$bits(words[i]),UVM_HEX);
    foreach(masks[i]) recorder.record_field($sformatf("masks[%0d]",i),masks[i],$bits(masks[i]),UVM_HEX);
    foreach(responses[i]) recorder.record_field($sformatf("responses[%0d]",i),responses[i],$bits(responses[i]),UVM_HEX);
    recorder.record_field("status",status,$bits(status),UVM_HEX);
    recorder.record_field("opt_enable",opt_enable,$bits(opt_enable),UVM_HEX);
    recorder.record_field("opt_open_drain",opt_open_drain,$bits(opt_open_drain),UVM_HEX);
    recorder.record_field("opt_hold_cycles",opt_hold_cycles,$bits(opt_hold_cycles),UVM_HEX);
    recorder.record_field("opt_stable_cycles",opt_stable_cycles,$bits(opt_stable_cycles),UVM_HEX);
    recorder.record_field("opt_rising",opt_rising,$bits(opt_rising),UVM_HEX);
    recorder.record_field("opt_falling",opt_falling,$bits(opt_falling),UVM_HEX);
    recorder.record_field("completion",completion,$bits(completion),UVM_HEX);
    recorder.record_field("started",started,$bits(started),UVM_HEX);
    recorder.record_field("finished",finished,$bits(finished),UVM_HEX);
  endfunction
  function new(string name="gpio_item");
    super.new(name);
    mask='1; data=1;
  endfunction
endclass

class gpio_sample extends uvm_sequence_item;
  `uvm_object_utils(gpio_sample)
  logic [31:0] out_data;
  logic [31:0] oe;
  logic [31:0] pin_in;
  time stamp;
  function new(string name="gpio_sample"); super.new(name); endfunction
endclass
