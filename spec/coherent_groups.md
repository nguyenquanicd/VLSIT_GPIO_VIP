# Independent coherent capture groups

Set `coherent_groups` on a GPIO responder interface before continuous capture. Each entry is an N-bit mask for one group. Use nonempty, disjoint masks whose union covers the configured rise, fall, trigger and vector masks. Keep `independent_pins` clear. An empty queue retains the original single coherent group.

Every group qualifies its whole vector using its own stability history and the maximum applicable threshold for its selected pins. A transition or unknown sample in one group does not restart the others. Qualification, observed levels and edge masks are combined into the existing recorded packet. The passive pad monitor applies the same grouping to independently sampled resolved pad values.

When a trigger requires specific levels, those pins must still qualify. The existing all-edges option continues to require all configured edges. A level-only capture with no trigger mask waits for every group to qualify. Parallel reply admission, ticketing and drive overlap rules continue to operate on the published event records.

The example uses three coherent groups, including one with pin 64 on an arbitrary-width pad bank.


~~~systemverilog

  logic clk,rst_n;
  tri [64:0] pads;
  gpio_responder_if #(65) peer(clk,rst_n,pads);
  task automatic configure();
    peer.continuous_capture=1;
    peer.parallel_replies=1;
    peer.capture_capacity=8;
    peer.rise_mask[0]=1;
    peer.rise_mask[32]=1;
    peer.fall_mask[64]=1;
    peer.coherent_groups='{65'h3,65'h100000000,65'h10000000000000000};
    peer.rise_ticks[0]=2;
    peer.rise_ticks[32]=5;
    peer.fall_ticks[64]=3;
  endtask

~~~


Runtime qualification remains NOT_RUN.

## GPIO edge coincidence window

See [Bound the age of accumulated GPIO edges before event capture](edge_history.md). Runtime qualification remains NOT_RUN.
