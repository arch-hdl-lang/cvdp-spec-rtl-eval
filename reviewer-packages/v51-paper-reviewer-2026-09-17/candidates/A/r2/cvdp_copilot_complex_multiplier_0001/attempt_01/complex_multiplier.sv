//! ---
//! spec_md: doc/specs/complex_multiplier.md
//! tags: [complex, multiplier, signed]
//! ---
//!
//! 1-cycle-latency complex multiplier. Multiplies two signed 16-bit complex
//! inputs and presents 32-bit signed real/imag results one clock later.
/// Complex multiplier (1-cycle latency, async active-low reset)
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

  logic signed [31:0] a32;
  logic signed [31:0] b32;
  logic signed [31:0] c32;
  logic signed [31:0] d32;
  logic signed [31:0] ac;
  logic signed [31:0] bd;
  logic signed [31:0] ad;
  logic signed [31:0] bc;
  logic signed [31:0] real_out;
  logic signed [31:0] imag_out;
  // 1-cycle registered outputs (visible one clock after sampling inputs)
  // Widen inputs to 32-bit signed for modular same-width arithmetic
  assign a32 = $signed({{(32-16){a_real[16-1]}}, a_real});
  assign b32 = $signed({{(32-16){b_real[16-1]}}, b_real});
  assign c32 = $signed({{(32-16){a_imag[16-1]}}, a_imag});
  assign d32 = $signed({{(32-16){b_imag[16-1]}}, b_imag});
  // Use wrapping operators to keep intermediate results at 32 bits
  assign ac = 32'(a32 * b32);
  assign bd = 32'(c32 * d32);
  assign ad = 32'(a32 * d32);
  assign bc = 32'(c32 * b32);
  assign real_out = 32'(ac - bd);
  assign imag_out = 32'(ad + bc);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // schedule outputs to appear one cycle later
      result_real <= real_out;
      result_imag <= imag_out;
    end
  end

endmodule

