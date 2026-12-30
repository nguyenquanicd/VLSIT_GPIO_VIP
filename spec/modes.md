# GPIO · Piecewise rail clamp integration

## Usage

At every sampling edge the pad integrator locates crossings of either clamp knee and integrates the remaining interval with the updated conductance. This also handles constant currents on a floating node. Observe clamp_a at each sample.

## Integration

Inputs are piecewise constant over each update interval. Align the sample clock to stimulus changes. Physical ESD tolerance requires device data.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)

See [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.
