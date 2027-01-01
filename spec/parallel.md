# Continuous GPIO groups and parallel responses

Set continuous_capture before serve. Select filtering and scheduling independently. Configure the interface before starting the typed UVM responder or calling serve directly.

| Option | Zero | One |
| --- | --- | --- |
| independent_pins | Qualify configured vectors together | Qualify pins outside explicit coherent groups separately |
| parallel_replies | Serve one event at a time in capture order | Overlap pulses on independent pad groups |

## Group qualification

The group includes all rise, fall and trigger masks plus vector_mask. An empty union selects every pad. The complete group must hold one known value for the maximum of stable_clocks, one and every selected pin's applicable high or low threshold. Any selected change restarts the interval. X/Z invalidates the affected baseline. The next accepted known value on that pin establishes a baseline without an edge. Outside the group, data shows raw values and qualified stays clear. The passive pad monitor uses the same group but always sees resolved levels. The responder excludes locally driven pins unless include_driven_pins is enabled. Keep output-only pins out of the group when they would prevent capture.

## Example

Two stable rising edges on pins 0 and 1 request eight-clock pulses on pin 32 and open-drain pin 64 respectively. Edges captured together request both outputs in one response. Run configure_peer once, then run peer.serve(), answer() and an outcomes consumer concurrently. With a UVM responder use its analysis ports instead of competing mailbox consumers.

~~~systemverilog
  import gpio_responder_pkg::*;
  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  task automatic configure_peer();
    peer.independent_pins=0; peer.stable_clocks=2; peer.continuous_capture=1;
    peer.parallel_replies=1; peer.max_active=2;
    peer.ticket_mode=1; peer.reply_timeout=32; peer.report_outcomes=1;
    peer.rise_mask[0]=1; peer.rise_mask[1]=1;
    peer.open_drain[64]=1; peer.pull_up[64]=1;
  endtask
  task automatic answer();
    packet q,r;
    forever begin
      peer.requests.get(q);
      r=new();
      r.mask='{0,0,0}; r.data='{0,1,0};
      r.mask[1][0]=q.rose[0][0];
      r.mask[2][0]=q.rose[0][1];
      r.count=8;
      if(!peer.reply_to(q,r)) $display("Stale ticket %0d",q.ticket);
    end
  endtask
~~~

## Parallel scheduling

* One process updates all outputs together on falling edges. At each edge it retires completed jobs, samples replies and starts eligible pulses. count defaults to one clock when zero. delay_cycles starts at the falling edge that accepts the answer. max_active zero permits as many jobs as capture_capacity allows. peak_active reports the high-water mark.
* Ticket deadlines start at capture. A reply available at the deadline is accepted. Zero reply_timeout disables expiration. An unanswered ticket reserves no pins. A later answer can therefore start first. For deterministic timing post responses before the falling edge. Blocking FIFO mode waits for the next policy in capture order. A nonblocking miss completes with NO_POLICY.
* A known reply reserves every masked pin, including an open-drain release. Among available replies the older capture has priority over overlapping newer ones, including during its delay. Active pulses finish without preemption. Disjoint jobs can pass waiting jobs. An X/Z mask within the pad width yields INVALID_MASK and increments invalid_masks. Missing mask words select all pins in the word. Provide explicit masks.
* Enable report_outcomes to obtain answer_cycle, start_cycle, end_cycle and blocked_cycles. The first three count rising samples at the corresponding falling edges. blocked_cycles counts eligible cycles lost to overlap or concurrency limits. reserved records mask bits, enabled records effective drive enables and mismatch latches any rising sample where a definitely enabled pad was unknown or differed from the intended drive. A mismatch alone does not establish its electrical cause.
* Reset releases pads and discards pending work. Serial behavior and deadlines remain as described in [continuous capture](continuous.md). Runtime qualification is pending.

## Multi-phase replies

See [multi-phase GPIO responses](phases.md) for staggered output timing, release checks and per-phase outcomes.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](responder_qualification.md). Runtime qualification remains NOT_RUN.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.

## Mixing groups and independent pins

See [Mixing GPIO groups and independent pins](coherent_groups.md#mixing-groups-and-independent-pins). Runtime qualification remains NOT_RUN.
