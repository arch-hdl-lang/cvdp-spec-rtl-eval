//! ---
//! spec_md: doc/specs/complex_multiplier.md
//! tags: [complex, multiplier, signed, latency-1]
//! ---
//!
//! 1-cycle-latency complex multiplier. Multiplies two signed 16-bit complex
//! inputs and presents 32-bit signed real/imag outputs one cycle later.
/// Complex multiplier module.
///
/// Computes (a_real + j a_imag) * (b_real + j b_imag) =
/// (a_real*b_real - a_imag*b_imag) + j(a_real*b_imag + a_imag*b_real).
module complex_multiplier (
  input logic clk,
  input logic arst_n,
  input logic signed [15:0] a_real,
  input logic signed [15:0] a_imag,
  input logic signed [15:0] b_real,
  input logic signed [15:0] b_imag,
  output logic signed [31:0] result_real,
  output logic signed [31:0] result_imag
);

  logic signed [31:0] ac;
  logic signed [31:0] bd;
  logic signed [31:0] ad;
  logic signed [31:0] bc;
  logic signed [32:0] real_calc;
  logic signed [32:0] imag_calc;
  logic signed [31:0] real_out;
  logic signed [31:0] imag_out;
  // clock and asynchronous active-low reset
  // 16-bit signed inputs
  // 32-bit signed outputs with 1-cycle registered latency
  // Combinational intermediate products are 32-bit signed
  assign ac = a_real * b_real;
  assign bd = a_imag * b_imag;
  assign ad = a_real * b_imag;
  assign bc = a_imag * b_real;
  // Compute results: arithmetic may widen by 1 bit, so keep a 33-bit intermediate
  assign real_calc = ac - bd;
  assign imag_calc = ad + bc;
  // Narrow to the 32-bit output width (truncates high bit if present)
  assign real_out = 32'(real_calc);
  assign imag_out = 32'(imag_calc);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // assign the computed values to the 1-cycle-latency output ports
      result_real <= real_out;
      result_imag <= imag_out;
    end
  end

endmodule

