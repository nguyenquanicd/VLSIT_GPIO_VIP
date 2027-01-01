# GPIO pad bus hold

A bus keeper holds the last resolved logic level after the external or local driver releases the pad. Enable it only on the pads being modeled. Both the resolved digital pin model and the RC model support bus hold.

## Resolved digital pads

Set `keeper_enable[pad]` on `gpio_responder_if`. The keeper learns a known 0 or 1 from the resolved pad and drives that level at weak strength. It retains its previous state during X or Z samples. A stronger driver can change the pad level and therefore the remembered state. This applies to a push-pull driver or an open-drain driver pulling low. The keeper does not pull an open-drain line high after release unless high was the last known state.

Reset or disabling the keeper clears its remembered state. An uninitialized keeper releases the pad until a known level appears. A configured internal pull-up or pull-down takes precedence over the keeper's weak output on the same pad. The keeper still observes that resolved level, so it can hold it after the fixed pull is removed. `keeper_last` reports the remembered state. Existing GPIO capture and reply logic observes the resolved pad.

~~~systemverilog
gpio_responder_if #(32) peer(clk, rst_n, pads);
initial peer.keeper_enable[3] = 1;
~~~

## RC pad model

Call `gpio_analog_if.configure_keeper(index, resistance_ohm)` before the first sample. A resistance of zero disables bus hold. The keeper contributes a conductance of `1 / resistance_ohm` to the remembered rail. It uses each pad's calibrated supply and receiver thresholds, including pads at different supply voltages in one bank. Fixed pulls, driver resistance, clamps and injected or leakage currents contribute separately to the RC calculation.

The keeper learns when a known driver or a single bias pull brings the voltage into a valid logic region. It keeps its previous state while the voltage remains between thresholds, or while opposing enabled drivers contend. The new feedback state applies to the next integration interval. For short drive or release events, enable `track_edges` with a reference clock fast enough to sample the expected voltage transitions. `keeper_current_a` reports the current the keeper supplies to the node, with negative values indicating current sunk by the keeper.

~~~systemverilog
if(!analog_pads.configure_keeper(3,80_000.0))
  $fatal(1,"Invalid pad keeper setup");
~~~

Use the part's characterized resistance and drive strengths for voltage-sensitive stimulus. Runtime qualification remains NOT_RUN.

[Texas Instruments application report, bus-hold feedback and drive behavior](https://www.ti.com/lit/an/slva746/slva746.pdf#page=6)
