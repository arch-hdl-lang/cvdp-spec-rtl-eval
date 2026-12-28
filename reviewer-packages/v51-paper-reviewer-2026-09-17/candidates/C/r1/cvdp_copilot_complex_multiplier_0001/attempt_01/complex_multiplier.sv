/// Complex multiplier: (a_real + j a_imag) * (b_real + j b_imag)
/// Async active-low reset (arst_n). One-cycle latency (registered outputs).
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
  logic signed [31:0] real_next;
  logic signed [31:0] imag_next;
  // 16-bit signed inputs
  // 32-bit signed outputs, registered with 1-cycle latency
  // Combinational multiplications and accumulation
  assign ac = a_real * b_real;
  assign bd = a_imag * b_imag;
  assign ad = a_real * b_imag;
  assign bc = a_imag * b_real;
  // Use wrapping arithmetic to keep the result width at 32 bits
  assign real_next = 32'(ac - bd);
  assign imag_next = 32'(ad + bc);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      result_imag <= 0;
      result_real <= 0;
    end else begin
      // assign to 1-cycle registered outputs
      result_real <= real_next;
      result_imag <= imag_next;
    end
  end

endmodule

