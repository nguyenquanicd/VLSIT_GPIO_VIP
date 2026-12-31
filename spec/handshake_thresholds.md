# Per-pin handshake thresholds

Use p_pin_stable on gpio_pin_program_seq, or pass pin_stable after latch on either pin_program interface. Leave it empty for the original phase-wide stability check. When present, supply one entry for each physical pin in each phase, ordered by phase then ascending pin index without word padding. For a 40-pin port the first entry of phase two is index 40.

A zero entry inherits the phase threshold in stable. A nonzero override is allowed only on a watched pin and must fit the phase deadline. Continue to supply a positive stable value for every phase with a watch mask. Invalid input is rejected before driving pins.

Each watched pin qualifies after its own consecutive matches. Edge-qualified pins must first observe the transition selected by their expected level. With latch clear, the phase completes when all watched pins currently satisfy their thresholds. With latch set, each qualifying pin retains its result independently until phase end. During and after a partial phase, differences reports which pins remain unqualified, while samples gives the latest sampled levels.

The 40-pin example drives pin 0 and waits for rising edges on pins 32 and 33. The pulses may occur at different times. Pin 32 requires two samples and pin 33 requires five.

~~~systemverilog
  import gpio_vip_pkg::*;
  task automatic example(gpio_phase_agent #(40) agent);
    gpio_pin_program_seq seq=new();
    seq.command.p_drives='{1,0};
    seq.command.p_masks='{1,0};
    seq.command.p_watch='{0,3};
    seq.command.p_expected='{0,3};
    seq.command.p_edges='{0,3};
    seq.command.p_latch='{1};
    seq.command.p_ticks='{24};
    seq.command.p_stable='{1};
    repeat(40) seq.command.p_pin_stable.push_back(0);
    seq.command.p_pin_stable[32]=2;
    seq.command.p_pin_stable[33]=5;
    seq.command.p_budget=24;
    seq.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](completion_threshold.md). Runtime qualification remains NOT_RUN.
