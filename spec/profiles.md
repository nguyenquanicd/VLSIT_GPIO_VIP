# GPIO · Pad calibration, current injection, leakage and clamp response

## Usage

load_pad reads nine numbers in order, VDD in volts, capacitance in pF, A/B/pull resistances in ohms, low/high threshold fractions, diode knee in volts and clamp resistance in ohms. Set injection_a and leakage_a per pad in amperes. clamp_a is signed rail current. Zero clamp resistance disables the branch.

## Integration

Inputs are piecewise constant over each update interval. Align the sample clock to stimulus changes. Physical ESD tolerance requires device data.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)

See [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Piecewise rail clamp integration

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.
