// SPDX-License-Identifier: Apache-2.0
// Shared by the legacy 32-pin port and arbitrary-width resolved pad banks.
task automatic pin_program(input logic [31:0] drives[$],masks[$],drain[$],watch[$],expected[$],
    input int unsigned ticks[$],stable[$],budget,input bit release_last,
    output logic [31:0] samples[$],differences[$],drive_faults[$],
    output int unsigned durations[$],completed,elapsed,status,
    input logic [31:0] edges[$]={},input bit latch[$]={},
    input int unsigned pin_stable[$]={},min_qualified[$]={});
  localparam int W=($bits(pin_in)+31)/32;
  bit done;
  status=1; completed=0; elapsed=0;
  samples.delete(); differences.delete(); drive_faults.delete(); durations.delete();
  if(!budget || !ticks.size() || ticks.size()!=stable.size() ||
     64'(ticks.size())*W!=drives.size() || masks.size()!=drives.size() ||
     (drain.size() && drain.size()!=W && drain.size()!=drives.size()) ||
     (edges.size() && edges.size()!=drives.size()) ||
     (pin_stable.size() && pin_stable.size()!=64'(ticks.size())*$bits(pin_in)) ||
     (latch.size() && latch.size()!=ticks.size()) ||
     (min_qualified.size() && min_qualified.size()!=ticks.size()) || watch.size()!=drives.size() ||
     expected.size()!=watch.size()) return;
  foreach(ticks[i]) begin
    int unsigned selected;
    selected=0;
    if(!ticks[i] || stable[i]>ticks[i]) return;
    for(int k=0;k<$bits(pin_in);k++) begin
      int w,b;
      w=i*W+k/32; b=k%32;
      if($isunknown({masks[w][b],watch[w][b]}) ||
         (masks[w][b] && $isunknown(drives[w][b])) ||
         (drain.size() && $isunknown(drain[drain.size()==W?k/32:w][b]))) return;
      if(edges.size() && ($isunknown(edges[w][b]) ||
         (edges[w][b] && (!watch[w][b] || $isunknown(expected[w][b]))))) return;
      if(pin_stable.size()) begin
        int unsigned override_ticks;
        override_ticks=pin_stable[i*$bits(pin_in)+k];
        if(override_ticks && (!watch[w][b] || override_ticks>ticks[i])) return;
      end
      if(watch[w][b]) selected++;
    end
    if((selected!=0)!=(stable[i]!=0)) return;
    if(min_qualified.size() &&
       ($isunknown(min_qualified[i]) || min_qualified[i]>selected)) return;
  end
  if(rst_n!==1) begin idle(); status=6; return; end
  status=0;
  fork begin
    fork
      begin
        tick();
        foreach(ticks[i]) begin
          int unsigned streak,held[$bits(pin_in)],required[$bits(pin_in)],minimum;
          bit armed[$bits(pin_in)],qualified[$bits(pin_in)],sticky,per_pin;
          logic [$bits(pin_in)-1:0] prior,next_value,next_oe;
          sticky=latch.size() && latch[i];
          minimum=min_qualified.size()?min_qualified[i]:0;
          per_pin=sticky || pin_stable.size()!=0 || minimum!=0;
          prior=pin_in;
          streak=0;
          for(int k=0;k<$bits(pin_in);k++) begin
            int w,b;
            w=i*W+k/32; b=k%32;
            held[k]=0; qualified[k]=0;
            required[k]=stable[i];
            if(pin_stable.size() && pin_stable[i*$bits(pin_in)+k])
              required[k]=pin_stable[i*$bits(pin_in)+k];
            armed[k]=!edges.size() || !edges[w][b];
            next_value[k]=drives[w][b];
            next_oe[k]=masks[w][b] && !(drain.size() && drain[drain.size()==W?k/32:w][b] && next_value[k]);
          end
          {out_data,oe}={next_value,next_oe};
          repeat(W) begin
            samples.push_back(0); differences.push_back(0); drive_faults.push_back(0);
          end
          durations.push_back(0);
          repeat(ticks[i]) begin
            bit matched;
            int unsigned matched_pins;
            sample_edge(); elapsed++; durations[i]++; matched=1; matched_pins=0;
            for(int k=0;k<$bits(pin_in);k++) begin
              int w,b;
              w=i*W+k/32; b=k%32;
              samples[w][b]=pin_in[k];
              if(edges.size() && edges[w][b]) begin
                if(pin_in[k]!==expected[w][b]) armed[k]=0;
                else if(prior[k]===~expected[w][b]) armed[k]=1;
              end
              prior[k]=pin_in[k];
              differences[w][b]=watch[w][b] && (!armed[k] || pin_in[k]!==expected[w][b]);
              if(per_pin && watch[w][b]) begin
                if(differences[w][b]) held[k]=0;
                else if(held[k]<required[k]) held[k]++;
                if(!sticky || held[k]>=required[k]) qualified[k]=held[k]>=required[k];
                differences[w][b]=!qualified[k];
              end
              if(differences[w][b]) matched=0;
              else if(watch[w][b]) matched_pins++;
              if(next_oe[k] && pin_in[k]!==next_value[k]) drive_faults[w][b]=1;
            end
            if(minimum) matched=matched_pins>=minimum;
            if(!matched) streak=0;
            else if(per_pin) streak=stable[i];
            else streak++;
            if((stable[i] && streak>=stable[i]) || elapsed==budget) break;
          end
          tick();
          if(stable[i]?streak<stable[i]:durations[i]<ticks[i]) begin status=4; break; end
          completed++;
          if(elapsed==budget && completed<ticks.size()) begin status=4; break; end
        end
        done=1;
      end
      wait(rst_n!==1);
    join_any
    disable fork;
  end join
  if(!done || rst_n!==1) status=6;
  if(status || release_last) idle();
endtask
