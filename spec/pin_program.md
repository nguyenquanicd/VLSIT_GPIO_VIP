# GPIO controller handshake programs

Call pin_program on gpio_if for the original 32-bit signals or gpio_phase_if #(N) for a resolved pad bank. The same gpio_pin_program_seq runs on the existing active sequencer and on the dedicated gpio_phase_agent #(N). Set the latter driver's vif using uvm_config_db with the matching virtual gpio_phase_if #(N) type. The dedicated agent accepts only pin program commands. Do not drive the same pins with both controllers.

## Example

Connect this 40-pin bus to the [responder handshake example](phase_waits.md). Configure the responder before the first trigger. Pin 0 triggers the response and pin 32 reports readiness. Pin 33 acknowledges readiness for two samples and then returns low.

```systemverilog
  import gpio_vip_pkg::*;
  logic clk,rst_n;
  tri [39:0] pads;
  gpio_phase_if #(40) bus(clk,rst_n,pads);
  task automatic example(gpio_phase_agent #(40) agent);
    gpio_pin_program_seq s;
    s=new();
    s.command.p_drives='{0,0, 1,0, 1,2, 0,0};
    s.command.p_masks='{1,2, 1,2, 1,2, 1,2};
    s.command.p_drain='{0,0};
    s.command.p_watch='{0,0, 0,1, 0,1, 0,0};
    s.command.p_expected='{0,0, 0,1, 0,1, 0,0};
    s.command.p_ticks='{2,24,2,4};
    s.command.p_stable='{0,2,2,0};
    s.command.p_budget=40;
    s.command.p_release_last=1;
    s.start(agent.sequencer);
  endtask
```

## Layout and timing

The task uses the command field names below without the p_ prefix. Each vector occupies ceil(N/32) words in low-first order. Append phases consecutively. Unused high bits of the final word are ignored.

- p_drives and p_masks give the value and enable of every phase. p_drain is one common vector, one vector per phase or empty. On selected open-drain pins a high value releases the pad.
- p_watch and p_expected select and compare resolved levels with exact four-state equality. Supply zero watch masks for fixed-duration phases. Values outside watched positions are ignored.
- p_ticks is the maximum sample count for each phase. p_stable is the required consecutive match count. Zero selects a fixed hold. A positive threshold requires a nonempty watch mask and cannot exceed the corresponding deadline.
- p_budget bounds total rising-edge samples. The final allowed sample can satisfy the condition. Drives change on falling edges. A successful program releases outputs by default in UVM. Clear p_release_last to hold the final phase. Timeout or reset releases the pins. A malformed request returns before driving.

## Results

p_samples and p_differences give the last resolved vector and outstanding watch differences for each started phase. p_drive_faults latches any disagreement while driving. A drive fault is diagnostic and does not by itself stop the sequence. p_durations counts samples per started phase. p_completed excludes an unfinished phase and p_elapsed counts all samples.

p_status is 0 for completion, 1 for invalid input, 4 for a phase or global deadline and 6 for reset. The dedicated agent reports deadline expiry as TIMEOUT. The original agent also has an outer watchdog and reset policy. Inspect its completion before using command outputs. Provide a running reference clock.

Runtime qualification remains NOT_RUN.

## Per-pin handshake stability

See [Qualify GPIO handshake phases with per pin stability thresholds](handshake_thresholds.md). Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](completion_threshold.md). Runtime qualification remains NOT_RUN.
