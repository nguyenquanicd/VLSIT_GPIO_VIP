# GPIO interrupt peer

Instantiate `gpio_irq_if #(N)` on the resolved pad net. It samples pads on rising reference-clock edges and adds no pad drive. The bit positions in the enable masks, clear and test inputs, and all outputs correspond directly to pad indices.

| Setting or signal | Behavior |
| --- | --- |
| `rise_enable`, `fall_enable` | Select interrupts on qualified transitions. Both masks can enable the same pad. |
| `high_enable`, `low_enable` | Select interrupts while the filtered pad is at the selected level. |
| `irq_enable` | Gates delivery on `irq`. Pending state can accumulate while delivery is masked. |
| `clear_pending` | Clears selected bits of sticky pending state on the sample edge. |
| `test_event` | Sets the selected pending bits independently of pad level and input filtering. |
| `event_samples` | Indicates the events sampled on the most recent clock, including active level triggers and test events. |

A new event takes precedence over a simultaneous clear. An asserted level trigger sets or maintains pending until the filtered level changes. Masking delivery keeps pending available for later service. Reset clears pending, event state and filter history. Mode settings remain configured.

Configure `stable_clocks` and optional per-pad `rise_ticks` and `fall_ticks` before traffic. A zero per-direction threshold inherits the default. During qualification of a new known level, the filter continues to present the last accepted level. An unknown or high-impedance input invalidates that level. Initial qualification, including the first known level after X or Z, establishes a baseline without generating an edge interrupt. A level interrupt can still trigger on the first qualified sample.

~~~systemverilog
tri [64:0] pads;
logic [64:0] clear_pending='0, test_event='0;
wire [64:0] pending, events, irq;
gpio_irq_if #(65) irq_peer(clk, rst_n, pads, clear_pending, test_event,
                          pending, events, irq);
initial begin
  irq_peer.stable_clocks = 3;
  irq_peer.rise_enable[64] = 1;
  irq_peer.low_enable[3] = 1;
  irq_peer.irq_enable[64] = 1;
end
~~~

This is a digital observation and stimulus peer for GPIO interrupt handling. Its masks and clear inputs can be wired to an environment's register model or driven directly. For an example of hardware edge and level selectors and write-one-to-clear interrupt state, see the [OpenTitan GPIO register reference](https://opentitan.org/book/hw/ip/gpio/doc/registers.html).

Runtime qualification remains NOT_RUN.
