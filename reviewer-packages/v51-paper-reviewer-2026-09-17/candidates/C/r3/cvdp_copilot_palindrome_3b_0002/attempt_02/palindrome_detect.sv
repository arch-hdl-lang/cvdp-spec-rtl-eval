module palindrome_detect #(
  parameter int N = 3
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  logic [N-1:0] next_shift;
  // palindrome width (3 for this task)
  // synchronous, active-high reset (spec)
  // internal state: shift register holding the most-recent N-1 bits
  // we only need N-1 stored bits (previous samples); the newest bit is
  // concatenated each cycle with the incoming sample to form the N-bit window
  logic [N - 1-1:0] shift_r;
  // next shifted window (combinational view of the upcoming N-bit window)
  assign next_shift = {shift_r, bit_stream};
  // default clock for sequential blocks
  always_ff @(posedge clk) begin
    if (reset) begin
      palindrome_detected <= 0;
      shift_r <= 0;
    end else begin
      // update the shift register synchronously: store the top N-1 bits of the
      // new N-bit window (drop the newest LSB which is the current sample)
      // store the newest N-1 bits for the next cycle. For example when
      // N==3 we want shift_r_next = next_shift[1:0] (the two most-recent
      // samples), which is selected with [N-2 -: N-1]. The previous slice
      // used N-1 -: N-1 and mistakenly reloaded the old register value.
      shift_r <= next_shift[N - 2 -: N - 1];
      // detect N-bit palindrome: for N==3 the condition is MSB == LSB
      // drive the 1-cycle registered output (palindrome_detected has 1-cycle latency)
      palindrome_detected <= next_shift[N - 1] == next_shift[0];
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_partsel_down_0: assert property (@(posedge clk) disable iff (reset) ((N - 2) < (N)) && ((N - 2) >= ((0) - 1)))
    else $fatal(1, "BOUNDS VIOLATION: palindrome_detect._auto_bound_partsel_down_0");
  _auto_bound_bitsel_1: assert property (@(posedge clk) disable iff (reset) int'(N - 1) < (N))
    else $fatal(1, "BOUNDS VIOLATION: palindrome_detect._auto_bound_bitsel_1");
  // synopsys translate_on

endmodule

