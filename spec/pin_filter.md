# Independent pad qualification

Configure gpio_responder_if #(N) before arming the peer. The default vector trigger retains the original semantics. Set independent_pins to enable a separate consecutive-sample counter per pin. The resolved pad at arming time supplies its baseline.

* stable_clocks is the default threshold. Nonzero rise_ticks[k] and fall_ticks[k] override the high and low dwell times. A change of candidate restarts that pin's streak. X and Z invalidate its baseline. A subsequent qualified known level reestablishes the baseline without generating an edge.
* Set rise_mask and fall_mask to accumulate requested edges. Setting require_all_edges waits for every requested direction, including both edges of a pin if both masks select it. Otherwise one qualifying edge suffices. Edges remain latched until the request is issued.
* Every pin selected by trigger_mask must currently be qualified and match trigger_value. Leave both edge masks empty for level-only triggering. With all three masks empty, every pin must be qualified. The default responder rearms after serving the reply. Enable continuous_capture to queue events during reply processing.
* Request data holds accepted levels. side combines qualifying edges. rose and fell retain direction. qualified and unknown_seen report current stability and the history of X/Z since arming. Pack each field in low-first 32-bit words and ignore padding beyond count. In ticket mode, respond using the published request handle.
* Use gpio_pad_monitor #(N) with its own virtual interface binding to observe pads during reply delays and drive windows. Its transitions analysis port publishes the initial sample, accepted-level changes and qualification changes. Here rose and fell describe one sample and unknown_seen spans the reset epoch. The monitor does not start serve or dequeue requests. Leave pull_up and pull_down disabled for observation alone.

Use the [GPIO interrupt peer](interrupts.md) to apply these qualification rules to persistent interrupt status on a resolved pad bank.

## Active 32-bit service

gpio_wait_pins_seq uses the active gpio_agent sequencer. Its command accepts p_rise_mask, p_fall_mask, p_level_mask, p_level_value, p_require_all, p_defaults_ticks and p_deadline. Each optional p_high_ticks or p_low_ticks queue is empty or has exactly 32 entries. Zero entries inherit the default. Provide a positive default and deadline and select at least one edge or level.

Inspect p_rose, p_fell, p_levels, p_unknown_seen and p_elapsed. Status 0 means the condition was met. Status 1 rejects invalid configuration. Status 4 returns partial results at the sample deadline. Size the outer UVM watchdog above the deadline. For corresponding passive timing use monitor_rise_ticks, monitor_fall_ticks and monitor_stable_ticks on gpio_cfg.

## Integration example

The independent 65-pad example waits for pin 64 rising and pin 2 falling with pin 11 high. Supply clk and rst_n, bind peer to the parameterized responder and observer using uvm_config_db, and instantiate those components in your environment. The separate active-service task uses the original 32-bit agent.

~~~systemverilog
  import gpio_vip_pkg::*;
  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  gpio_pad_monitor #(65) observer;
  initial begin
    peer.independent_pins=1;
    peer.require_all_edges=1;
    peer.stable_clocks=2;
    peer.rise_mask[64]=1; peer.rise_ticks[64]=5;
    peer.fall_mask[2]=1; peer.fall_ticks[2]=3;
    peer.trigger_mask[11]=1; peer.trigger_value[11]=1;
    peer.ticket_mode=1;
  end
  task automatic await_event(gpio_agent agent);
    gpio_wait_pins_seq s=new();
    s.command.p_defaults_ticks=2;
    s.command.p_deadline=500;
    s.command.p_rise_mask=32'h80;
    repeat(32) s.command.p_high_ticks.push_back(0);
    s.command.p_high_ticks[7]=6;
    s.start(agent.sequencer);
  endtask
~~~

Digital filtering operates on sampled logic values. Pad characterization and physical limits remain device-specific. Runtime qualification is pending.

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.
