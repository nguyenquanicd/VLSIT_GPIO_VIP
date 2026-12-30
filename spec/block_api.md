# GPIO block API

Masked vectors, per-pin open drain, hold intervals, stable input filtering, rising and falling event masks. Reference profile — Project GPIO profile.

Create a gpio_seq and assign transaction = gpio_item::type_id::create("request") on that sequence. Set transaction.extended_mode to 1. Fill transaction.words and optional masks using push_back before starting on the active sequencer. Each entry is a 32-bit four-state value. Set the scalar options explicitly as needed. These options are independent of the original single-request fields.

Each entry drives one vector and is overwritten by the stable input. Optional masks override enable per entry. Open-drain bits release on high. Responses hold selected edges. Configure the timeout above the total settling time.

| Transaction field | Initial value |
|---|---|
| opt_enable | '1 |
| opt_open_drain | 0 |
| opt_hold_cycles | 1 |
| opt_stable_cycles | 1 |
| opt_rising | '1 |
| opt_falling | '1 |

Status 0 indicates task completion, 1 rejects an invalid option or length, 2 reports a bus or frame error, 3 reports busy or arbitration loss, and 4 reports reset or watchdog expiry. Inspect responses and words after the sequence finishes. A partial result following reset is invalid. Increase cfg.max_cycles for long transfers.

The initial single-role scope is extended below. This is an unqualified source extension. Pin samples are available through monitor.samples. They do not constitute a protocol decoder or compliance evidence.


## Updated scope

Digital resolved pulls, contention and event-driven pad replies. Wire both ends to a resolved net. Select pulls and trigger masks before serving.

Use characterized pad parameters. Sampled voltages and clamp current cannot establish physical ESD tolerance. See [responder usage](responder.md).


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
