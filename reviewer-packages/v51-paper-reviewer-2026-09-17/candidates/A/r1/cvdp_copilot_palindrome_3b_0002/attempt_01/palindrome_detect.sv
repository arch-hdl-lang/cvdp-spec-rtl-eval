//! ---
//! spec_md: doc/specs/palindrome_detect.md
//! tags: [palindrome, stream, detector]
//! ---
//!
//! 3-bit palindrome detector.
//!
/// Top-level palindrome detector for a 3-bit palindrome (N=3).
/// Emits `palindrome_detected` when three consecutive stream bits form a palindrome
/// (bit[t] == bit[t-2]). Synchronous reset (active-high) and clocked on rising edge.
module palindrome_detect #(
  parameter int N = 3
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  logic palindrome;
  // synchronous active-high reset
  // Use the default rising-edge clock for seq blocks in this module
  // 3-stage shift register to hold the latest 3 samples
  logic shift0;
  // newest bit (t)
  logic shift1;
  // middle bit (t-1)
  logic shift2;
  // oldest bit (t-2)
  // Synchronous update of the shift register with active-high reset
  // Palindrome condition for length 3: first == last
  assign palindrome = shift0 == shift2;
  // Drive the output combinationally from the registered history
  assign palindrome_detected = palindrome;
  always_ff @(posedge clk) begin
    if (reset) begin
      shift0 <= 1'b0;
      shift1 <= 1'b0;
      shift2 <= 1'b0;
    end else begin
      shift2 <= shift1;
      shift1 <= shift0;
      shift0 <= bit_stream;
    end
  end

endmodule

