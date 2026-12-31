# GPIO capture during reply processing

This example uses independent_pins and continuous_capture with parallel_replies cleared. The [per-pin thresholds](pin_filter.md) remain active through response waits, delays and output pulses. The default serial responder is unchanged. Configure masks and policy settings before starting traffic.

## Example

Call configure_peer before starting peer.serve(). Run handle_one in a loop in parallel with serve. The example responds to a qualified rising edge on pin 64 or falling edge on pin 2 while pin 11 is qualified high. It pulls open-drain pin 33 low for six clocks. Supply a pull-up to observe a high level on release.

~~~systemverilog
  import gpio_responder_pkg::*;
  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  task automatic configure_peer();
    peer.independent_pins=1; peer.continuous_capture=1;
    peer.report_outcomes=1; peer.ticket_mode=1; peer.capture_capacity=8; peer.reply_timeout=24;
    peer.rise_mask[64]=1; peer.fall_mask[2]=1;
    peer.trigger_mask[11]=1; peer.trigger_value[11]=1;
    peer.stable_clocks=2; peer.rise_ticks[64]=4;
    peer.open_drain[33]=1;
  endtask
  task automatic handle_one();
    packet request,reply=new();
    peer.requests.get(request);
    reply.data='{0,0,0}; reply.mask='{0,2,0};
    reply.delay_cycles=3; reply.count=6;
    if(!peer.reply_to(request,reply))
      $display("expired or reset ticket %0d",request.ticket);
  endtask
~~~

## Event capture

* Each rising reference edge updates the filter. Edges accepted together form a single record. If require_all_edges is set, the requested directions accumulate until all have occurred. The selected levels must also match. An emitted or dropped event clears the accumulated edge and unknown history.
* A level-only trigger fires once until a selected pin qualifies at the opposite level. Set repeat_levels to sample every matching cycle. With all masks empty, the first fully qualified sample triggers and loss of qualification rearms the group.
* By default an actively driven pad is excluded from qualification. After release the first stable level establishes a new baseline. This avoids treating local output pulses as external edges. Set include_driven_pins to observe resolved levels during drive, including contention. Avoid self-trigger loops.
* The capture_capacity default is 64. It includes the currently serviced request. A full queue drops the newest event without consuming a ticket or a reply. pending_count() reports occupancy. peak_pending and dropped_events expose queue pressure. Each accepted record carries sample_cycle, captured_at and the cumulative dropped_before count.

## Reply selection

Tickets are published immediately. Applications can answer them in any order using the original handles. With parallel_replies cleared, one driver serves replies in capture order. The reply_timeout starts when a ticket reaches the head and counts falling clock intervals. Zero waits indefinitely. Expiration invalidates the handle and advances the queue without driving. Reply delay and drive duration are separate from the timeout.

For FIFO operation, blocking_reply waits for a policy. In continuous nonblocking mode a missing policy skips drive. Supply a mask word for every group of 32 pins to restrict output enables. Missing mask words default to all ones. Keep one consumer per mailbox.

## Outcomes

Set report_outcomes to publish terminal snapshots on the outcomes mailbox or the typed UVM responder's outcomes analysis port. Drain this mailbox separately in direct mode. The mailbox is unbounded. Outcomes carry finished_at, the original sample and a status of DRIVEN, EXPIRED, OVERFLOW or NO_POLICY. Overflow occurs before ticket assignment. An overflow notice can precede outcomes for older events.

served_events, expired_tickets, dropped_events and skipped_events are per-reset counters. Reset releases outputs, cancels in-flight work and invalidates tickets without emitting a terminal snapshot for canceled entries. Select flush_on_reset to discard queued mailbox records as well. Otherwise use epoch to distinguish earlier observations.

Runtime qualification is pending.

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.

## Multi-phase replies

See [multi-phase GPIO responses](phases.md) for staggered output timing, release checks and per-phase outcomes.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.
