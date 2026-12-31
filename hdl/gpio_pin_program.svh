// SPDX-License-Identifier: Apache-2.0
// Shared by the legacy 32-pin port and arbitrary-width resolved pad banks.
task automatic pin_program(input logic [31:0] drives[$],masks[$],drain[$],watch[$],expected[$],
    input int unsigned ticks[$],stable[$],budget,input bit release_last,
    output logic [31:0] samples[$],differences[$],drive_faults[$],
    output int unsigned durations[$],completed,elapsed,status);
  localparam int W=($bits(pin_in)+31)/32;
  bit done;
  status=1; completed=0; elapsed=0;
  samples.delete(); differences.delete(); drive_faults.delete(); durations.delete();
  if(!budget || !ticks.size() || ticks.size()!=stable.size() ||
     64'(ticks.size())*W!=drives.size() || masks.size()!=drives.size() ||
     (drain.size() && drain.size()!=W) || watch.size()!=drives.size() ||
     expected.size()!=watch.size()) return;
  foreach(ticks[i]) begin
    bit selected;
    selected=0;
    if(!ticks[i] || stable[i]>ticks[i]) return;
    for(int k=0;k<$bits(pin_in);k++) begin
      int w,b;
      w=i*W+k/32; b=k%32;
      if($isunknown({masks[w][b],watch[w][b]}) ||
         (masks[w][b] && $isunknown(drives[w][b])) ||
         (drain.size() && $isunknown(drain[k/32][b]))) return;
      selected|=watch[w][b];
    end
    if(selected!=(stable[i]!=0)) return;
  end
  if(rst_n!==1) begin idle(); status=6; return; end
  status=0;
  fork begin
    fork
      begin
        tick();
        foreach(ticks[i]) begin
          int unsigned streak;
          logic [$bits(pin_in)-1:0] next_value,next_oe;
          streak=0;
          for(int k=0;k<$bits(pin_in);k++) begin
            int w,b;
            w=i*W+k/32; b=k%32;
            next_value[k]=drives[w][b];
            next_oe[k]=masks[w][b] && !(drain.size() && drain[k/32][b] && next_value[k]);
          end
          {out_data,oe}={next_value,next_oe};
          repeat(W) begin
            samples.push_back(0); differences.push_back(0); drive_faults.push_back(0);
          end
          durations.push_back(0);
          repeat(ticks[i]) begin
            bit matched;
            sample_edge(); elapsed++; durations[i]++; matched=1;
            for(int k=0;k<$bits(pin_in);k++) begin
              int w,b;
              w=i*W+k/32; b=k%32;
              samples[w][b]=pin_in[k];
              differences[w][b]=watch[w][b] && pin_in[k]!==expected[w][b];
              if(differences[w][b]) matched=0;
              if(next_oe[k] && pin_in[k]!==next_value[k]) drive_faults[w][b]=1;
            end
            if(matched) streak++; else streak=0;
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
