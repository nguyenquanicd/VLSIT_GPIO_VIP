# GPIO stimulus and coverage

Set rising and falling masks independently. The driver waits for stable_ticks identical samples and returns changes in responses.

The active agent supplies cfg to its sequencer. Use the block sequence for combinations or a named variant for a fixed constraint. The sequence randomizes at start if the caller has not randomized it. Each start consumes one configuration. Read last_item after completion. A window holds the sequencer until all slots complete or the watchdog aborts it. Set max_cycles for the entire request. Span counts decoded words.

The opt-in gpio_error_seq drives UNKNOWN_ENABLE for one sample and restores idle. Its exp_chk_id names gpio_chk_pkg::CHECK_ID. Use a four-state simulator for X injection. A peer can accept an invalid transfer or remain stalled. Isolate negative traffic and reset the peer before resuming normal operation. An expected ID does not suppress or confirm the assertion.

## Sequence classes

- gpio_block_seq
- gpio_drive_seq
- gpio_open_drain_seq
- gpio_sample_seq
- gpio_debounce_seq
- gpio_error_seq

## Example inside a UVM task

```systemverilog
gpio_block_seq s = new();
if (!s.randomize() with { count == 1; }) $fatal;
s.start(agent.sequencer);
```

## Coverage

With en_cov enabled the monitor supplies the subscriber independently of external listeners. COV-GPIO-OUTCOME samples malformed and reset-aborted records. COV-GPIO-MODES excludes those records and crosses enable with span and each remaining field individually.

Observed fields include enable, rising, falling, unknown. These are coverage definitions. No coverage percentage or compliance result is available.

## Source files

- [hdl/gpio_checker.sv](../hdl/gpio_checker.sv)
- [uvm/gpio_agent.svh](../uvm/gpio_agent.svh)
- [uvm/gpio_coverage.svh](../uvm/gpio_coverage.svh)
- [uvm/gpio_driver.svh](../uvm/gpio_driver.svh)
- [uvm/gpio_item.svh](../uvm/gpio_item.svh)
- [uvm/gpio_monitor.svh](../uvm/gpio_monitor.svh)
- [uvm/gpio_vip_pkg.sv](../uvm/gpio_vip_pkg.sv)
- [uvm/seq/gpio_library.svh](../uvm/seq/gpio_library.svh)


## Sequenced operations

See [multi-step UVM operations](services.md) for command fields and an example.
