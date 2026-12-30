// SPDX-License-Identifier: Apache-2.0


task automatic transfer_block(
  input int unsigned enable, open_drain, hold_cycles, stable_cycles, rising, falling,
  inout logic [31:0] words[$],
  input logic [31:0] masks[$],
  output logic [31:0] responses[$],
  output int unsigned status
);
  status=0; responses.delete();
  begin : execute_block
  logic [31:0] prev,v;
  int count;
  if(!words.size() || stable_cycles==0 || (masks.size() && masks.size()!=words.size())) begin status=1; return; end
  prev=pin_in;
  foreach(words[i]) begin
    out_data=words[i]; oe=(masks.size()?masks[i]:enable)&~(open_drain&out_data);
    repeat(hold_cycles) tick();
    count=0;
    while(count<stable_cycles) begin
      tick();
      if(count==0 || pin_in!==v) begin v=pin_in; count=1; end
      else count++;
    end
    responses.push_back((~prev&v&rising)|(prev&~v&falling));
    words[i]=v; prev=v;
  end
  end
endtask


// A transition is qualified independently on each enabled lane.
task automatic wait_edges(input logic [31:0] rise_mask,fall_mask,
    input int unsigned stable_ticks,deadline,input bit require_all,
    output logic [31:0] rose,fell,unknown_seen,output int unsigned elapsed,status);
  logic [31:0] accepted,v;
  int unsigned stable[32];
  rose=0; fell=0; unknown_seen=0; elapsed=0; status=1;
  if(!stable_ticks || !deadline || !(rise_mask|fall_mask) || $isunknown({rise_mask,fall_mask})) return;
  accepted=pin_in;
  foreach(stable[k]) begin stable[k]=0; unknown_seen[k]=$isunknown(accepted[k]); end
  while(elapsed<deadline) begin
    sample_edge(); v=pin_in; elapsed++;
    foreach(stable[k]) begin
      if($isunknown(v[k])) begin stable[k]=0; unknown_seen[k]=1; end
      else if($isunknown(accepted[k])) begin accepted[k]=v[k]; stable[k]=0; end
      else if(v[k]==accepted[k]) stable[k]=0;
      else begin
        stable[k]++;
        if(stable[k]>=stable_ticks) begin
          accepted[k]=v[k]; stable[k]=0;
          if(v[k]) rose[k]|=rise_mask[k]; else fell[k]|=fall_mask[k];
        end
      end
    end
    if(require_all?(rose==rise_mask && fell==fall_mask):(|(rose|fell))) begin status=0; return; end
  end
  status=4;
endtask
