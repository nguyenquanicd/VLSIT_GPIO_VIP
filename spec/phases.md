# Multi-phase GPIO responses

One response packet can stagger pin assertions, release individual pins and check resolved values during turnaround. Use the existing typed responder post or reply_to API. The same packet works with one-at-a-time capture, continuous serial service and [parallel scheduling](parallel.md). Leaving all phase input queues empty preserves the single-pulse policy.

## Packet layout

Each step has one positive phase_ticks duration in clocks. For N pins, append ceil(N / 32) words to each vector queue per step, starting with pins 0 through 31. The last word ignores bits outside N. Always give a complete mask and data vector for each step, including all-zero masks during idle gaps.

| Field | Meaning |
|---|---|
| phase_mask | Select push-pull or open-drain outputs using the configured open_drain vector |
| phase_data | Requested pin values. A one releases an open-drain pin |
| phase_check | Optional mask for additional observations, including released pins |
| phase_expect | Four-state expected pad levels for phase_check |

Supply both optional queues in full or omit both. Any phase input activates this format. count, mask and data then have no effect on drive timing. delay_cycles still applies once before the first phase. Zero durations, inconsistent lengths and X/Z in in-range mask or check bits reject the whole response before any drive. INVALID_PHASE and invalid_phases distinguish these cases from single-pulse mask errors.

## Timing and results

The scheduler snapshots the response. Each phase starts on a falling edge and spans the requested number of rising samples. The next phase replaces it at the following falling edge without an extra idle clock. A parallel job reserves the union of all requested and checked pins for its full duration, including releases and gaps. Disjoint jobs may proceed concurrently. max_active counts jobs. Use separate jobs to interleave other activity on the same pins.

Enable report_outcomes and consume outcomes. A DRIVEN record reports completion even when samples disagree. Inspect the following fields.

* phase_start gives one start cycle per step. Continuous modes use sample_cycle. Single-event mode reports relative cycles from the answer, including delay_cycles.
* phase_enabled gives the effective output enables after open-drain conversion. phase_mismatch latches disagreements in the same step-major word layout. A definitely enabled pin must resolve to a known matching value. Explicit checks additionally compare against phase_expect using exact four-state equality.
* reserved, enabled and mismatch summarize the complete job. Reset under serve releases the pads and cancels pending work. A digital mismatch alone cannot identify the external driver or prove physical contention.

## Example

Run setup before starting peer.serve and answer concurrently. Consume peer.outcomes separately. A rising edge on pin 0 requests a seven-clock response. Pin 32 is high for the first five clocks. Pin 64 pulls low for the middle three clocks, then releases to a weak pull-up. The last phase checks that it reads high. The three phases reserve pins 32 and 64 together.

~~~systemverilog
  import gpio_responder_pkg::*;
  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  task automatic setup();
    peer.continuous_capture=1; peer.parallel_replies=1;
    peer.report_outcomes=1; peer.ticket_mode=1;
    peer.rise_mask[0]=1; peer.open_drain[64]=1; peer.pull_up[64]=1;
  endtask
  task automatic answer();
    packet q,r;
    forever begin
      peer.requests.get(q);
      r=new();
      r.phase_ticks='{2,3,2};
      r.phase_mask='{0,1,0, 0,1,1, 0,0,1};
      r.phase_data='{0,1,0, 0,1,0, 0,0,1};
      r.phase_check='{0,0,0, 0,0,0, 0,0,1};
      r.phase_expect='{0,0,0, 0,0,0, 0,0,1};
      if(!peer.reply_to(q,r)) $display("Expired ticket %0d",q.ticket);
    end
  endtask
~~~

Runtime qualification remains deferred.

## Conditional phase completion

See [stable pad waits and timeouts](phase_waits.md) for bounded request and acknowledgement handshakes.
