# GPIO sequenced operations

Set both direction masks explicitly. The initial pin state establishes a baseline. Each lane has an independent stability counter. Unknown samples restart the counter and set p_unknown_seen. An internal deadline reports status 4 with partial masks.

## Example inside a UVM task

```systemverilog
gpio_wait_edges_seq s = new();
s.command.p_rise_mask=1;
s.command.p_fall_mask=2;
s.command.p_stable_ticks=3;
s.command.p_deadline=500;
s.command.p_require_all=1;
s.start(agent.sequencer);
```

[Service commands](../uvm/gpio_services.svh)

| Sequence | Inputs | In/out | Outputs |
|---|---|---|---|
| gpio_wait_edges_seq | p_rise_mask, p_fall_mask, p_stable_ticks, p_deadline, p_require_all | — | p_rose, p_fell, p_unknown_seen, p_elapsed, p_status |

## Dependent operations

Queue distinct gpio_item instances or the corresponding command classes (replace the final _seq with _cmd) in gpio_chain_seq.requests. The sequence locks the sequencer, clones each request and stores the completed copy in results. Override prepare_step to consume earlier results before sending the next request. first_error is zero based and defaults to −1. Set stop_on_error to zero to continue after a device error. Reset or watchdog abort always stops the chain.

Each service uses the existing active driver's hooks and watchdog. Configure all arguments explicitly. Use command.completion and command.status first. Output and in/out arguments may be stale after cancellation. Inspect protocol fields for device outcomes. Sequencer ownership does not imply a continuous chip select or a bus lock.


Runtime qualification remains deferred.


## Independent pad qualification

See [directional thresholds, combined triggers and passive observation](pin_filter.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.

## Multi-phase replies

See [multi-phase GPIO responses](phases.md) for staggered output timing, release checks and per-phase outcomes.

## Conditional phase completion

See [stable pad waits and timeouts](phase_waits.md) for bounded request and acknowledgement handshakes.

## Controller handshake programs

See [multi-phase pin programs](pin_program.md) for resolved input waits and timed drives across 32-bit and wider banks.

## Edge handshakes

See [Qualify GPIO handshakes by fresh edges and independent stable intervals](edge_handshakes.md). Runtime qualification remains NOT_RUN.

## Per-pin handshake stability

See [Qualify GPIO handshake phases with per pin stability thresholds](handshake_thresholds.md). Runtime qualification remains NOT_RUN.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](responder_qualification.md). Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](completion_threshold.md). Runtime qualification remains NOT_RUN.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.

## Mixing groups and independent pins

See [Mixing GPIO groups and independent pins](coherent_groups.md#mixing-groups-and-independent-pins). Runtime qualification remains NOT_RUN.
