//! ---
//! spec_md: doc/specs/palindrome_detect.md
//! tags: [palindrome, stream, shift-register]
//! ---
//!
//! 3-bit palindrome detector: asserts `palindrome_detected` when three
//! consecutive input bits form a palindrome (bit[t] == bit[t-2]).
/// Top-level 3-bit palindrome detector.
/// Detects a length-3 palindrome on a serial bit stream with synchronous
/// active-high reset. Output is a 1-cycle registered indication aligned
/// with the sampled window (one-cycle output latency).
module palindrome_detect #(
  parameter int N = 3,
  localparam int COUNT_W = $clog2(N + 2)
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  logic [N-1:0] next_shift;
  logic [COUNT_W-1:0] next_count;
  logic next_valid;
  logic next_pal_raw;
  logic next_pal;
  // Local width for a small saturating counter that tracks how many bits
  // have been observed (keeps detection inactive until at least N samples).
  // Shift register holding the most recent N bits; LSB = newest sample.
  logic [N-1:0] shift_r;
  // Count of received samples, saturates at N.
  logic [COUNT_W-1:0] count_r;
  // Next-state combinational helpers.
  assign next_shift = {shift_r[N - 2:0], bit_stream};
  assign next_count = count_r < COUNT_W'(N) ? (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1) : count_r;
  assign next_valid = next_count >= COUNT_W'(N);
  assign next_pal_raw = next_shift[0] == next_shift[2];
  assign next_pal = next_valid && next_pal_raw;
  always_ff @(posedge clk) begin
    if (reset) begin
      count_r <= 0;
      shift_r <= 0;
    end else begin
      // Update state registers synchronously with active-high reset semantics.
      shift_r <= next_shift;
      count_r <= next_count;
      // Drive the 1-cycle registered output: becomes visible one cycle after
      // the sampled window is formed (aligned with shift_r update semantics).
    end
  end
  always_ff @(posedge clk) begin
    palindrome_detected <= next_pal;
  end

endmodule

