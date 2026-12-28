//! ---
//! spec_md: doc/specs/palindrome_detect.md
//! tags: [palindrome, serial, detect]
//! ---
//!
//! 3-bit palindrome detector for a serial bit stream. Detects length-3
//! palindromes (bit[t] == bit[t-2]) with a synchronous active-high reset.
/// 3-bit palindrome detector.
///
/// Produces a registered one-cycle indication when three consecutive
/// sampled bits form a palindrome (current bit equals the bit two cycles ago).
module palindrome_detect #(
  parameter int N = 3
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  //! Implementation notes:
  //! Uses a 2-stage shift history (prev1, prev2). On each rising edge we
  //! shift in the newest bit and update the registered output `pal_r`.
  logic prev1;
  logic prev2;
  logic pal_r;
  // palindrome of length 3 when bit_stream == prev2
  // drive the output port from the registered result
  assign palindrome_detected = pal_r;
  always_ff @(posedge clk) begin
    if (reset) begin
      prev1 <= 0;
      prev2 <= 0;
      pal_r <= 0;
    end else begin
      prev2 <= prev1;
      prev1 <= bit_stream;
      pal_r <= bit_stream == prev2;
    end
  end

endmodule

