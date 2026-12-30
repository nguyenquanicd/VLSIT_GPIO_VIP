# GPIO · Dual-driver real-number pad voltage and contention model

## API

gpio_analog_if accepts two drivers and weak pulls per pad. Configure vdd, ra, rb, rpull, cap_pf and input threshold ratios. The reference clock advances an RC step and updates voltage, current_a, current_b, sampled and contention. Sampled is X between thresholds. The floating node retains charge.

## Integration limits

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance.

Use the updated sim/gpio_vip.f from the repository root with UVM compiled first. Additional standalone interfaces and modules require explicit instantiation. The default UVM agent does not automatically enable them. Run standalone tasks only while their pins have no other active driver. Provide external reset and timeout handling.

## Source map

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)
- [hdl/gpio_responder_if.sv](../hdl/gpio_responder_if.sv)
- [hdl/gpio_if.sv](../hdl/gpio_if.sv)
- [hdl/gpio_block.svh](../hdl/gpio_block.svh)

## Reference and evidence

Design reference — Project GPIO electrical abstraction. Development source only. Simulation, conformance, coverage, mutation and independent RTL qualification are NOT_RUN. Never substitute these stimulus utilities for a separately sourced RTL DUT.


## Pad calibration, current injection, leakage and clamp response

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Piecewise rail clamp integration

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Edge-triggered RC integration and injected current steps

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
