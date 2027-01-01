# GPIO · Edge-triggered RC integration and injected current steps

## Usage

Enable track_edges before stimulus. Drive and pull transitions integrate the preceding interval using held inputs. Use set_current(pad,injected,leakage) to schedule an immediate current change. ref_clk still samples the trajectory between changes. Keep the static calibration fixed during a run.

## Integration

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance.

Use sim/gpio_vip.f from the VIP root with the UVM library available. Instantiate optional interfaces explicitly. Assign one owner per driven signal and provide reset and a testbench timeout.

## Implementation

- [hdl/gpio_advanced.sv](../hdl/gpio_advanced.sv)

See [advanced modes](modes.md), [profile API](profiles.md), [earlier extensions](extensions.md), [responder](responder.md) and [transfer tasks](block_api.md).

## Status

Design reference — Project GPIO electrical abstraction. Runtime qualification is NOT_RUN. Stimulus policies cannot serve as independent RTL DUTs.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](continuous.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](parallel.md) for pin ownership, timing and readback mismatches.

## Multi-phase replies

See [multi-phase GPIO responses](phases.md) for staggered output timing, release checks and per-phase outcomes.

## Conditional phase completion

See [stable pad waits and timeouts](phase_waits.md) for bounded request and acknowledgement handshakes.

## Controller handshake programs

See [multi-phase pin programs](pin_program.md) for resolved input waits and timed drives across 32-bit and wider banks.

## Edge handshakes

See [Qualify GPIO handshakes by fresh edges and independent stable intervals](edge_handshakes.md). Runtime qualification remains NOT_RUN.

## Per-pin handshake stability

See [Qualify GPIO handshake phases with per pin stability thresholds](handshake_thresholds.md). Runtime qualification remains NOT_RUN.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](responder_qualification.md). Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](completion_threshold.md). Runtime qualification remains NOT_RUN.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.

## Mixing groups and independent pins

See [Mixing GPIO groups and independent pins](coherent_groups.md#mixing-groups-and-independent-pins). Runtime qualification remains NOT_RUN.
