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
