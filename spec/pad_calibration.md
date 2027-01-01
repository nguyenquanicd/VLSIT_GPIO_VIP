# Per-pad calibration and input hysteresis

`gpio_analog_if` uses its bank defaults for every pad unless an override is configured with `set_pad_calibration`. Configure overrides before the first integration step. Each pad retains independent voltage and current state, including when several pads use different supply voltages or pull resistances in the same bank.

The override takes supply voltage, capacitance, driver A and B resistance, separate pull-up and pull-down resistance, low and high threshold ratios, clamp knee and clamp resistance. Capacitance is in pF, resistances are in ohms, thresholds are fractions of the local supply, and knee and supply are in volts. Supply, capacitance, driver resistance and pull resistance must be positive. Zero clamp resistance disables clamping. The function returns false for an invalid index or calibration and leaves the previous override in place.

By default the input reports X between the two thresholds. Set `schmitt=1` for an override to retain the previous digital value in that band. The value first becomes known when voltage crosses outside the band. The same thresholds apply to reference-clock steps and edge-triggered steps. Driver and clamp current use the calibrated supply and resistance of the observed pad.

For configurable weak feedback to the remembered logic rail, see [GPIO pad bus hold](bus_keeper.md).

~~~systemverilog
  // Use a 1.8 V input with hysteresis on pad 3. Other pads retain bank defaults.
  if (!pads.set_pad_calibration(
        .index(3), .supply_v(1.8), .capacitance_pf(8.0),
        .driver_a_ohm(45.0), .driver_b_ohm(45.0),
        .pull_up_ohm(22000.0), .pull_down_ohm(47000.0),
        .low(0.3), .high(0.7), .knee(0.55), .clamp_resistance(20.0),
        .schmitt(1)))
    $fatal(1, "Invalid GPIO calibration");
~~~

Use `load_pad` to set the [bank defaults](profiles.md) from the existing nine-column calibration file. Its pull resistance applies to both directions on pads without overrides. Use `set_current` for time-varying injection and leakage with edge tracking enabled. Per-pad electrical calibration stays fixed during a run.
