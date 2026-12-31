# GPIO response phases with a handshake

Use the [multi-phase packet layout](phases.md) with the direct interface or typed UVM responder. The additional wait queues are optional. They work in single-event, continuous serial and parallel modes.

```systemverilog
  import gpio_responder_pkg::*;
  logic clk,rst_n;
  tri [39:0] pads;
  gpio_responder_if #(40) peer(clk,rst_n,pads);
  initial begin
    packet r;
    r=new();
    peer.continuous_capture=1;
    peer.parallel_replies=1;
    peer.independent_pins=1;
    peer.report_outcomes=1;
    peer.rise_mask[0]=1;
    r.phase_ticks='{16,2,12};
    r.phase_mask='{0,1,0,1,0,0};
    r.phase_data='{0,1,0,1,0,0};
    r.phase_stable='{2,0,1};
    r.phase_wait_mask='{0,2,0,0,0,2};
    r.phase_wait_value='{0,2,0,0,0,0};
    peer.replies.put(r);
    peer.serve();
  end

The example waits for a rising trigger on pin 0. It drives request pin 32 high and waits up to 16 samples for two consecutive high samples on ACK pin 33. It holds the request for two more clocks, releases it, then allows 12 clocks for ACK to go low. Provide external drive or pulls on input pins and consume outcomes separately.

## Conditions

Supply all three queues or omit them together. phase_stable has one entry per phase. phase_wait_mask and phase_wait_value use one group of ceil(N/32) low-first words per phase, including fixed steps.

- Zero stability selects a fixed duration and requires an empty selection mask for that phase.
- Positive stability requires at least one selected pin and cannot exceed phase_ticks. The duration becomes an inclusive deadline. All selected resolved levels must match together on consecutive rising clock edges. Each disagreement restarts the streak. A match on the last allowed edge succeeds.
- Matching uses four-state equality. Select Z explicitly to wait for a floating line. Use a known high expectation for open-drain release with a pull-up. Use phase_check separately for conditions that must hold throughout a phase.
- The parallel scheduler reserves all drive, check and wait pins for the entire response. Unrelated jobs can proceed. A completed wait advances on the following falling edge. A timeout retires the job at that edge and suppresses all its remaining steps.

## Outcomes

Set report_outcomes. PHASE_TIMEOUT identifies a failed pad wait. EXPIRED identifies a missing application reply. INVALID_PHASE rejects malformed wait queues. phase_timeouts counts failed waits in the current reset epoch.

phase_elapsed and phase_streak report actual samples and final consecutive matches per started phase. phase_wait_diff gives the latest disagreement mask in step-major order. Waiting for a transition does not set the sticky phase_mismatch flags unless an independent check or driven readback also fails. On timeout the final started phase is the one that expired. Reset releases pads and discards unfinished work.

Runtime qualification remains NOT_RUN.

## Controller handshake programs

See [multi-phase pin programs](pin_program.md) for resolved input waits and timed drives across 32-bit and wider banks.

## Edge handshakes

See [Qualify GPIO handshakes by fresh edges and independent stable intervals](edge_handshakes.md). Runtime qualification remains NOT_RUN.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](responder_qualification.md). Runtime qualification remains NOT_RUN.
