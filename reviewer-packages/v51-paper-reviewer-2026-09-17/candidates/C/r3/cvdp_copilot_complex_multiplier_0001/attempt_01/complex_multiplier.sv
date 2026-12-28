// Complex multiplier: one-cycle registered output, async active-low reset (arst_n)
// Computes (a_real + j a_imag) * (b_real + j b_imag) =
//   real = a_real*b_real - a_imag*b_imag
//   imag = a_real*b_imag + a_imag*b_real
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

  logic signed [31:0] mult_ar_br;
  logic signed [31:0] mult_ai_bi;
  logic signed [31:0] mult_ar_bi;
  logic signed [31:0] mult_ai_br;
  logic signed [31:0] real_comb;
  logic signed [31:0] imag_comb;
  // 1-cycle registered outputs (pipe_reg latency = 1). Reset tied to arst_n (async, active-low)
  // Combinational multiply/add tree. Intermediate products are 32-bit signed.
  assign mult_ar_br = a_real * b_real;
  assign mult_ai_bi = a_imag * b_imag;
  assign mult_ar_bi = a_real * b_imag;
  assign mult_ai_br = a_imag * b_real;
  // Use wrapping arithmetic to keep the result in 32 bits (no accidental widen).
  assign real_comb = 32'(mult_ar_br - mult_ai_bi);
  assign imag_comb = 32'(mult_ar_bi + mult_ai_br);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // Assign into 1-cycle output pipes. The "@1" notation makes latency explicit.
      result_real <= real_comb;
      result_imag <= imag_comb;
    end
  end

endmodule

