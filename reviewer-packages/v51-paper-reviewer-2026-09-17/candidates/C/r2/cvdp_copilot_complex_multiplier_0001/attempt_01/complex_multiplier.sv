/// Complex multiplier
/// Async active-low reset, one-cycle latency.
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

  logic signed [31:0] prod_ac;
  logic signed [31:0] prod_bd;
  logic signed [31:0] prod_ad;
  logic signed [31:0] prod_bc;
  logic signed [31:0] real_acc;
  logic signed [31:0] imag_acc;
  // 16-bit signed inputs (two's complement)
  // 32-bit signed outputs, 1-cycle registered latency
  // Combinational products (widen to 32 bits)
  assign prod_ac = a_real * b_real;
  assign prod_bd = a_imag * b_imag;
  assign prod_ad = a_real * b_imag;
  assign prod_bc = a_imag * b_real;
  // Compute 32-bit signed results (wrapped semantics on overflow).
  assign real_acc = 32'(prod_ac - prod_bd);
  assign imag_acc = 32'(prod_ad + prod_bc);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // Register outputs (visible next cycle)
      result_real <= real_acc;
      result_imag <= imag_acc;
    end
  end

endmodule

