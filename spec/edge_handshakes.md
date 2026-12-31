# Edge-qualified GPIO handshakes

Use [pin_program](pin_program.md) on either controller. The optional trailing arguments edges and latch map to p_edges and p_latch on gpio_pin_program_seq. Leave both empty for the existing simultaneous level check. The drain argument now accepts a vector per phase as well as the common vector or empty queue.

* Supply one edge mask per phase in the same low-word-first packing as watch. Each selected bit must be watched and have a known binary expectation. A high expectation requires a sampled 0 to 1 transition. A low expectation requires 1 to 0. The baseline is the resolved value immediately before applying that phase. Subsequent observations use rising clock edges. A preexisting match or transition from X or Z cannot arm the condition. A departure from the expected level requires another qualifying edge.
* With latch empty or zero for a phase, all watched bits must qualify together for stable consecutive samples. With latch set, each watched bit independently qualifies after stable consecutive matches and retains its qualification until phase end. Different pulses may satisfy the same phase without overlapping. Supply one latch bit per phase when used.
* differences reports unresolved conditions, including missing edges and unfinished independent stability intervals. samples always reports the most recent actual pin levels. For latched conditions these can differ from the requested levels after qualification. Pulses entirely between sample edges are invisible. The existing phase and global deadlines still apply.
* A per-phase drain mask lets one pin move from push-pull operation to open-drain release. The external circuit supplies any pull-up.

The example drives pin 0 low and then high. Pins 32 and 33 must each rise and remain high for two samples within 24 clocks. The last phase releases pin 0 for four clocks.

~~~systemverilog
  import gpio_vip_pkg::*;
  task automatic example(gpio_phase_agent #(40) agent);
    gpio_pin_program_seq s=new();
    s.command.p_drives='{0,0, 1,0, 1,0};
    s.command.p_masks='{1,0, 1,0, 1,0};
    s.command.p_drain='{0,0, 0,0, 1,0};
    s.command.p_watch='{0,0, 0,3, 0,0};
    s.command.p_expected='{0,0, 0,3, 0,0};
    s.command.p_edges='{0,0, 0,3, 0,0};
    s.command.p_latch='{0,1,0};
    s.command.p_ticks='{2,24,4};
    s.command.p_stable='{0,2,0};
    s.command.p_budget=30;
    s.command.p_release_last=1;
    s.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Per-pin handshake stability

See [Qualify GPIO handshake phases with per pin stability thresholds](handshake_thresholds.md). Runtime qualification remains NOT_RUN.

## Responder pin qualification

See [Qualify GPIO responder waits by resolved edge and individual pin thresholds](responder_qualification.md). Runtime qualification remains NOT_RUN.

## Handshake completion thresholds

See [Complete GPIO phases when a configurable number of watched pins qualify](completion_threshold.md). Runtime qualification remains NOT_RUN.
