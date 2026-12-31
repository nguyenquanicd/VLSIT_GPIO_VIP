# Per-pin qualification in responder phases

Use the normal phase_stable, phase_wait_mask and phase_wait_value queues. The optional phase_pin_stable queue has one entry per physical pin, ordered by phase and pin index without 32-bit padding. Zero inherits the phase threshold. A nonzero entry must belong to a watched pin and fit that phase deadline.

Use phase_wait_edges for one low-word-first edge mask per phase, packed like phase_wait_mask. Each selected bit must be watched and expect a known binary level. The initial reference is the resolved pad immediately before the phase applies its drive. Later samples must include a complementary-to-expected transition before the pin can qualify. Transitions from X or Z do not arm an edge. An unlatched pin that leaves its expected level needs a new qualifying edge.

Set phase_wait_latch for one latch bit per phase. A set bit preserves each independently qualified pin to phase end, so pulses need not overlap. A clear bit requires all watched pins to be qualified on the same sample. A phase ends at the following falling edge, or retires on its deadline with PHASE_TIMEOUT if required pins never qualify.

For qualified phases phase_wait_diff reports pins still unqualified. phase_streak retains the most recent run of simultaneous raw matches after edge arming. It can be zero at successful completion of a latched phase. The measured phase_elapsed and per-pad drive mismatches retain their existing meanings. The same policy works in serial and parallel responder modes.

The example drives pin 32 after the trigger and waits for independently latched rising edges on pins 33 and 34 with thresholds of two and five samples.

~~~systemverilog
  import gpio_responder_pkg::*;
  logic clk,rst_n;
  tri [39:0] pads;
  gpio_responder_if #(40) peer(clk,rst_n,pads);
  initial begin
    packet r;
    r=new();
    peer.rise_mask[0]=1;
    peer.report_outcomes=1;
    r.phase_ticks='{24};
    r.phase_mask='{0,1}; r.phase_data='{0,1};
    r.phase_stable='{1};
    r.phase_wait_mask='{0,6}; r.phase_wait_value='{0,6};
    r.phase_wait_edges='{0,6}; r.phase_wait_latch='{1};
    repeat(40) r.phase_pin_stable.push_back(0);
    r.phase_pin_stable[33]=2; r.phase_pin_stable[34]=5;
    peer.replies.put(r);
    peer.serve();
  end
~~~


Runtime qualification remains NOT_RUN.
