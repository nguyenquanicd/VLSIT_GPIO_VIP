# GPIO responder

Resolved bidirectional pads with weak pulls, open drain and timed input-triggered responses.

## Connection

Compile sim/gpio_vip.f with UVM. Use gpio_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The gpio_responder component in gpio_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default widths see the parameterized UVM integration guide.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual gpio_responder_if)::set(this,"peer","vif",bus);
peer = gpio_vip_pkg::gpio_responder::type_id::create("peer",this);
~~~

Declare peer as gpio_vip_pkg::gpio_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use gpio_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Legacy queue contents persist by default. Set flush_on_reset to discard stale policy entries.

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


## Triggered drive policy

The qualified input event opens a ticket. Specify the drive value, enable mask and hold count. The policy is serialized with the next trigger.

Set bus.ticket_mode before starting serve. The default is FIFO. When ticket mode is enabled, respond once to each published packet whose needs_reply flag is set. Use the original handle delivered through peer.observed or bus.requests. Keep all published packets read-only. A missing reply waits until reset. A response submitted with post cannot resolve a ticket.

~~~systemverilog
// In a subscriber with access to peer and the observed request q
gpio_responder_pkg::packet r = new();
r.data.push_back(32'h12);
if (q.needs_reply && !peer.reply_to(q,r))
  $warning("Stale or duplicate request");
~~~

reply_to returns zero for a foreign, duplicate, stale or unissued handle. It copies an accepted response before returning. Reset revokes outstanding tickets and their answers even when legacy queues persist. Direct interfaces provide the same reply_to function.

### Reset and ownership

Each observation is a packet snapshot with a monotonically increasing ticket and the current reset epoch. The UVM post method copies its argument. Configure flush_on_reset before service to discard pending requests and queued responses at an asserted reset during service. This includes any keyed policies, AXI read replies, UART mirror or USB endpoint queues present in this interface. Configuration tables and mapped storage remain separate. The default retains queued traffic. Direct users can call discard_queued while service is quiescent. Runtime qualification remains deferred.


## Parameterized UVM integration

N selects the pad count. Each packet uses low-to-high 32-bit slices. Use data for values and mask for output enables. Clear unused high bits in the last slice. Delay and drive duration remain measured in reference cycles.

See [interface types and example](typed_uvm.md).


## Independent pad qualification

See [directional thresholds, combined triggers and passive observation](pin_filter.md).

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.

## Multi-phase replies

See [multi-phase GPIO responses](phases.md) for staggered output timing, release checks and per-phase outcomes.

## Conditional phase completion

See [stable pad waits and timeouts](phase_waits.md) for bounded request and acknowledgement handshakes.
