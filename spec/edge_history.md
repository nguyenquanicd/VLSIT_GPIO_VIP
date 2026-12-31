# GPIO edge coincidence window

Set `edge_history_cycles` before starting continuous capture. The responder retains each qualified rising or falling edge for that many reference samples, including the sample on which it qualified. A setting of one permits edges from the current sample only. Zero retains the original unbounded history while an event waits for its trigger conditions.

Each monitored pin tracks rising and falling timestamps separately. Expired edges are removed before the trigger conditions are evaluated. A later edge of the same polarity refreshes that pin's timestamp. With `require_all_edges`, all requested events and level qualifiers must therefore be available within the configured window. The policy works with per-pin or coherent group filtering and serial or parallel replies.

When the window is enabled, an edge event provides `rise_at` and `fall_at` queues indexed by physical pin number. Missing entries use the all-ones cycle sentinel. A ticket and its outcome retain the capture timestamps. Inspect `expired_edges` to count pending edges discarded when they aged out. Sample times identify when the filter qualified the transition.

The example combines a rising edge and a falling edge in distinct coherent groups on a 65-pin bank. Each has its own stability threshold and both must qualify within the six-sample history window.


~~~systemverilog

  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  task automatic configure();
    peer.continuous_capture=1;
    peer.parallel_replies=1;
    peer.capture_capacity=8;
    peer.edge_history_cycles=6;
    peer.require_all_edges=1;
    peer.rise_mask[0]=1;
    peer.fall_mask[64]=1;
    peer.coherent_groups='{65'h3,65'h10000000000000000};
    peer.rise_ticks[0]=2;
    peer.fall_ticks[64]=3;
  endtask

~~~


Runtime qualification remains NOT_RUN.
