# GPIO · Piecewise rail clamp integration

## Usage

At every sampling edge the pad integrator locates crossings of either clamp knee and integrates the remaining interval with the updated conductance. This also handles constant currents on a floating node. Observe clamp_a at each sample.

## Integration

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Edge-triggered RC integration and injected current steps

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
