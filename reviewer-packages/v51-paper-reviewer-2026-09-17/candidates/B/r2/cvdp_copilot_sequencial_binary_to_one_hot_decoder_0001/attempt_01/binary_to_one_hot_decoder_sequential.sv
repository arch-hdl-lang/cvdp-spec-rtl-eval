// Parameterized sequential binary-to-one-hot decoder
// Module: binary_to_one_hot_decoder_sequential
// Converts a sampled binary input into a one-hot registered output.

module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input  logic [BINARY_WIDTH-1:0] i_binary_in,
  input  logic                   i_clk,
  input  logic                   i_rstb, // active-low asynchronous reset
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  // Sequential register: updates on rising edge of i_clk, async reset (active low)
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if (!i_rstb) begin
      o_one_hot_out <= '0;
    end else begin
      // Create a one-hot vector by shifting a single '1' placed in an
      // OUTPUT_WIDTH-wide vector. If i_binary_in is >= OUTPUT_WIDTH the
      // result of the shift is all zeros.
      o_one_hot_out <= ({{OUTPUT_WIDTH-1{1'b0}}, 1'b1} << i_binary_in);
    end
  end

endmodule
