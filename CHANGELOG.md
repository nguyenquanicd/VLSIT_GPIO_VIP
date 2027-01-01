# Unreleased

Added a parameterized GPIO interrupt peer with filtered edge and level modes, sticky pending state, write-one clearing and event injection.

Initial unverified initiator and pin monitor preview.

## Unreleased block API

Masked vectors, per-pin open drain, hold intervals, stable input filtering, rising and falling event masks. Verification deferred.


## Responder extension

Resolved bidirectional pads with weak pulls, open drain and timed input-triggered responses. [Integration and limitations](spec/responder.md). Verification deferred.


## Unreleased extended profile

Dual-driver real-number pad voltage and contention model. See [integration notes](spec/extensions.md).


## Pad calibration, current injection, leakage and clamp response

See the [profile API and configuration](spec/profiles.md). Runtime qualification is deferred.


## Piecewise rail clamp integration

See the [advanced mode API and configuration](spec/modes.md). Runtime qualification is deferred.


## Edge-triggered RC integration and injected current steps

See the [combined mode API](spec/combinations.md). Runtime qualification is deferred.


## Wide GPIO edge triggers with debounce and open drain

See the [peer and monitor API](spec/peer_modes.md). Runtime qualification is deferred.


## Resolved GPIO transition records

See the [decoded transfer API](spec/monitor.md). Clone any published transaction before retaining or modifying it. Runtime qualification is deferred.


## Constrained stimulus and functional coverage

See [sequence classes and monitor coverage](spec/stimulus.md). Runtime qualification remains deferred.


## Sequenced operations

See [multi-step UVM operations](spec/services.md) for command fields and an example.


## Per-pin stability filtering

Set monitor_stable_ticks above one to require consecutive equal input samples per pin before publishing a change. A value of one preserves raw timing. Unknown input states are reported immediately and restart qualification. Output drive and enable changes remain visible. The raw samples port is unchanged.

Runtime qualification remains deferred.


## Triggered drive policy

The qualified input event opens a ticket. Specify the drive value, enable mask and hold count. The policy is serialized with the next trigger.

See [response policy and reset behavior](spec/responder.md).


## Parameterized UVM integration

N selects the pad count. Each packet uses low-to-high 32-bit slices. Use data for values and mask for output enables. Clear unused high bits in the last slice. Delay and drive duration remain measured in reference cycles.

See [interface types and example](spec/typed_uvm.md).


## Independent pad qualification

See [directional thresholds, combined triggers and passive observation](spec/pin_filter.md).

## Continuous event capture

See [trigger queue, reply deadlines and event outcomes](spec/continuous.md).

## Concurrent responses

See [continuous group filtering and parallel pulses](spec/parallel.md) for pin ownership, timing and readback mismatches.

## Multi-phase replies

See [multi-phase GPIO responses](spec/phases.md) for staggered output timing, release checks and per-phase outcomes.

## Conditional phase completion

See [stable pad waits and timeouts](spec/phase_waits.md) for bounded request and acknowledgement handshakes.

## Controller handshake programs

See [multi-phase pin programs](spec/pin_program.md) for resolved input waits and timed drives across 32-bit and wider banks.

## Edge handshakes

See [Qualify GPIO handshakes by fresh edges and independent stable intervals](spec/edge_handshakes.md). Runtime qualification remains NOT_RUN.

## Per-pin handshake stability

See [Qualify GPIO handshake phases with per pin stability thresholds](spec/handshake_thresholds.md). Runtime qualification remains NOT_RUN.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](spec/responder_qualification.md). Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](spec/completion_threshold.md). Runtime qualification remains NOT_RUN.

## Independent coherent capture groups

See [Qualify multiple independent coherent GPIO groups during continuous capture](spec/coherent_groups.md). Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](spec/edge_history.md). Runtime qualification remains NOT_RUN.

## Mixing groups and independent pins

See [Mixing GPIO groups and independent pins](spec/coherent_groups.md#mixing-groups-and-independent-pins). Runtime qualification remains NOT_RUN.

## Per-pad electrical calibration

Configure mixed pad supplies, drive and pull resistances, clamp settings and Schmitt input thresholds. See [per-pad calibration](spec/pad_calibration.md).
