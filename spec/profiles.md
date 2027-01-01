# GPIO · Pad calibration, current injection, leakage and clamp response

## Usage

load_pad reads nine numbers in order, VDD in volts, capacitance in pF, A/B/pull resistances in ohms, low/high threshold fractions, diode knee in volts and clamp resistance in ohms. Set injection_a and leakage_a per pad in amperes. clamp_a is signed rail current. Zero clamp resistance disables the branch.

Use [per-pad calibration and input hysteresis](pad_calibration.md) for mixed pad supply voltages, pull resistances and digital receiver thresholds.

## Integration

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Piecewise rail clamp integration

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Edge-triggered RC integration and injected current steps

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.
