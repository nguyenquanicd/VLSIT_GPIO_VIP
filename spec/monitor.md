# GPIO · Resolved GPIO transition records

## Usage

Emit the first sample after reset and each subsequent change in drive, enable or resolved levels. words[0] is the four-state input. changed, rising, falling and unknown are bit masks.

Connect agent.monitor.transfers to a subscriber of gpio_transfer. The existing samples port continues to publish gpio_sample on the reference clock. Set cfg.en_monitor_ap to zero to suppress decoded publication. cfg.en_cov controls pin coverage construction and cfg.trace_en enables transaction logging.

The monitor holds an objection while a transfer is open. Its outstanding_ap publishes the current count, and in_reset records sampled reset state. cfg.drain_time_ns adds phase drain time. cfg.decode_limit defaults to 200000 sample clocks and zero disables expiration. Expiration flushes partial records with malformed set. Sampled reset publishes unfinished records with aborted_by_reset set before clearing the decoder.

For serial links choose a reference rate that resolves every protocol transition. Only the fields visible at sampled edges can be reconstructed.

The base driver calls item_done at completion, including cancellation. The completion enum distinguishes OK, ERROR, ABORTED_BY_RESET and TIMEOUT. The existing status is the BFM return code. Subclasses can override pre_drive, post_drive and post_observe. Payload comparison excludes timing, completion and diagnostic metadata. All scalar and queue payload fields retain physical positions. For a list of fields consult do_compare in the item and monitor sources.

Each published object is a new observation. Call clone() before retaining or modifying a received transaction.

## Integration

Edges are relative to the previous clock sample. The first record marks every bit changed.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [uvm/gpio_agent.svh](../uvm/gpio_agent.svh)
- [uvm/gpio_cfg.svh](../uvm/gpio_cfg.svh)
- [uvm/gpio_driver.svh](../uvm/gpio_driver.svh)
- [uvm/gpio_item.svh](../uvm/gpio_item.svh)
- [uvm/gpio_monitor.svh](../uvm/gpio_monitor.svh)

See [target behavior](peer_modes.md), [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Per-pin stability filtering

Set monitor_stable_ticks above one to require consecutive equal input samples per pin before publishing a change. A value of one preserves raw timing. Unknown input states are reported immediately and restart qualification. Output drive and enable changes remain visible. The raw samples port is unchanged.


## Independent pad qualification

See [directional thresholds, combined triggers and passive observation](pin_filter.md).

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.
