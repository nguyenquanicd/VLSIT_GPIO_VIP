# GPIO responder

Resolved bidirectional pads with weak pulls, open drain and timed input-triggered responses.

## Connection

Compile sim/gpio_vip.f with UVM. Use gpio_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The gpio_responder component in gpio_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual gpio_responder_if)::set(this,"peer","vif",bus);
peer = gpio_vip_pkg::gpio_responder::type_id::create("peer",this);
~~~

Declare peer as gpio_vip_pkg::gpio_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use gpio_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

Program trigger_mask and trigger_value. Reply mask selects pins, count selects hold clocks. Use blocking_reply for event-triggered policies.

## Limits

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance. See [extension API](extensions.md) for details. No qualification results.

## Companion API

Wire both ends to a resolved net. Select pulls and trigger masks before serving.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


## Extended profile

[Dual-driver real-number pad voltage and contention model](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Pad calibration, current injection, leakage and clamp response

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Piecewise rail clamp integration

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Edge-triggered RC integration and injected current steps

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
