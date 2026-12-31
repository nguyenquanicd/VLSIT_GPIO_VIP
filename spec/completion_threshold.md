# Handshake completion thresholds

Set `p_min_qualified` to one count per phase on `gpio_pin_program_seq`. Use a positive count to complete a phase when at least that many watched pins qualify. A zero count or an empty queue uses the original all-pins behavior. The controller rejects a positive count greater than the number of watched pins before driving any phase.

A positive count evaluates each watched pin against its own edge and stability conditions. It inherits the phase threshold except where `p_pin_stable` supplies an override. With latch disabled, the minimum number of pins must be qualified at the same sample. With latch enabled, each qualified pin contributes until the phase ends even if its level later changes.

The result includes the latest samples and a difference bit for every watched pin that is still unqualified. A threshold phase can therefore finish successfully with nonzero differences. The phase and shared command deadlines still apply. Direct `pin_program` calls accept the queue after `pin_stable` on both the legacy and arbitrary-width interfaces.

The example watches three rising edges with different stability counts and waits for two of those conditions to qualify.


~~~systemverilog

  import gpio_vip_pkg::*;
  task automatic wait_for_two(gpio_phase_agent #(40) agent);
    gpio_pin_program_seq seq=new();
    seq.command.p_drives='{1,0};
    seq.command.p_masks='{1,0};
    seq.command.p_watch='{0,7};
    seq.command.p_expected='{0,7};
    seq.command.p_edges='{0,7};
    seq.command.p_latch='{1};
    seq.command.p_ticks='{24};
    seq.command.p_stable='{1};
    repeat(40) seq.command.p_pin_stable.push_back(0);
    seq.command.p_pin_stable[32]=2;
    seq.command.p_pin_stable[33]=5;
    seq.command.p_pin_stable[34]=3;
    seq.command.p_min_qualified='{2};
    seq.command.p_budget=24;
    seq.start(agent.sequencer);
  endtask

~~~


Runtime qualification remains NOT_RUN.
