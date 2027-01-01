# GPIO · gpio_vip

**Development preview · NOT_RUN · no approved gates**

Masked vectors, per-pin open drain, hold intervals, stable input filtering, rising and falling event masks. See [current limits](spec/responder.md).

[Draft contract](spec/gpio_vip_spec.md) · [Interface and transfer task](hdl/gpio_if.sv) · [Active example](examples/quickstart/gpio_quickstart.sv) · [Passive example](examples/passive/gpio_passive.sv)

Compile UVM first and expose its macro headers. From this root use sim/quickstart.f or sim/passive.f. From an external directory use `python /path/to/sim/run.py quickstart vlog -sv +incdir+/path/to/uvm/src` with UVM mapped. Instantiate gpio_if(clk,rst_n) in your top, connect the peer pins, create the example environment in your test and set its virtual interface using the vif key. The active example issues one default request. The passive environment relies on the enclosing test for phase duration.

The sample stream is agent.monitor.samples. The item test checks constructor defaults only. No simulation, interoperability, coverage closure or release claim.

[Checker](hdl/gpio_checker.sv) · [Preview configuration](spec/vip_config.json) · [Parent catalog](https://github.com/nguyenquanicd/VLSIT_OPEN_VIP_CORE)

The preview configuration documents the source interface. It has not been approved as a flow input. The self-test covers item construction only. The shared base snapshot comes from VLSIT_ASIC_VIP_DESIGN_AI_FLOW d27f1da35e6d.

## Extended transfers

[Block API, protocol options and limitations](spec/block_api.md) · Development source, verification deferred.


## Responder extension

Resolved bidirectional pads with weak pulls, open drain and timed input-triggered responses. [Integration and limitations](spec/responder.md). Verification deferred.


Wire both ends to a resolved net. Select pulls and trigger masks before serving.

**Current limits** — Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance.


## Extended profile

[Dual-driver real-number pad voltage and contention model](spec/extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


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

## Base pin checks

See the [property inventory](spec/pin_checks.md) for strict_pins configuration, signal assumptions and runtime status.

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
