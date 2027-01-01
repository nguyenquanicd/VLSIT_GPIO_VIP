# GPIO · Wide GPIO edge triggers with debounce and open drain

## Usage

Instantiate gpio_responder_if #(N). Set rise_mask or fall_mask to arm edges. Either edge family can satisfy the trigger together with trigger_mask and trigger_value. stable_clocks selects consecutive stable pad samples. Request data and side are low-first chunks of sampled levels and triggering edges. Reply data and mask set value and enable. Open-drain high releases the selected line.

## Integration

Supply a positive pad count. Select vector stability or independent per-pin high and low thresholds. Weak pulls use digital resolution.

See [GPIO pad bus hold](bus_keeper.md) to retain the last valid pad level with a weak digital keeper or calibrated RC feedback.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_responder_if.sv](../hdl/gpio_responder_if.sv)

See [combined transfers](combinations.md), [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Independent pad qualification

See [directional thresholds, combined triggers and passive observation](pin_filter.md).

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.
