//! ---
//! spec_md: doc/specs/complex_multiplier.md
//! tags: [complex, multiplier, signed, arithmetic]
//! ---
//! Complex multiplier: multiplies two signed 16-bit complex numbers producing signed 32-bit results with 1-cycle latency.
/// Complex multiplier with 1-cycle latency and asynchronous active-low reset.
/// Computes (a_real + j a_imag) * (b_real + j b_imag) = (a_real*b_real - a_imag*b_imag) + j(a_real*b_imag + a_imag*b_real)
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

  logic signed [31:0] mul_ar_br;
  logic signed [31:0] mul_ai_bi;
  logic signed [31:0] mul_ar_bi;
  logic signed [31:0] mul_ai_br;
  //! The design samples inputs on the rising edge of clk. The external reset
  //! is asynchronous active-low (arst_n) and is wired to register reset fields
  //! so registers are cleared when arst_n is asserted low.
  // sampled inputs (registers) with async active-low reset
  logic signed [15:0] a_real_r;
  logic signed [15:0] a_imag_r;
  logic signed [15:0] b_real_r;
  logic signed [15:0] b_imag_r;
  // combinational intermediate 32-bit signed products (widening from 16->32)
  assign mul_ar_br = a_real_r * b_real_r;
  assign mul_ai_bi = a_imag_r * b_imag_r;
  assign mul_ar_bi = a_real_r * b_imag_r;
  assign mul_ai_br = a_imag_r * b_real_r;
  // compute next-cycle outputs and drive pipe_reg outputs (1-cycle latency)
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      a_imag_r <= 0;
      a_real_r <= 0;
      b_imag_r <= 0;
      b_real_r <= 0;
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // sample inputs
      a_real_r <= a_real;
      a_imag_r <= a_imag;
      b_real_r <= b_real;
      b_imag_r <= b_imag;
      // compute and schedule outputs for next cycle (truncate to 32 bits)
      result_real <= 32'(mul_ar_br - mul_ai_bi);
      result_imag <= 32'(mul_ar_bi + mul_ai_br);
    end
  end

endmodule

