//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder_sequential.md
//! tags: [decoder, onehot, sequential]
//! ---
//!
//! Sequential binary-to-one-hot decoder. Samples i_binary_in on the rising
//! edge of i_clk and updates a registered one-hot output vector on the same
//! rising edge. Active-low asynchronous reset clears the output to zeros.
/// Sequential binary-to_one_hot decoder.
module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic i_clk,
  input logic i_rstb,
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] base_one;
  logic [OUTPUT_WIDTH-1:0] idx_wide;
  logic [OUTPUT_WIDTH-1:0] one_hot_val;
  //! Samples on rising i_clk; async active-low reset (i_rstb) clears output.
  // internal combinational one-hot generation
  // produce a one-hot with bit i_binary_in set when in-range, else zero
  assign base_one = OUTPUT_WIDTH'(1);
  assign idx_wide = OUTPUT_WIDTH'(i_binary_in);
  assign one_hot_val = idx_wide < OUTPUT_WIDTH ? base_one << idx_wide : 0;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_one_hot_out <= 0;
    end else begin
      // sample input & update registered output on the same rising edge
      o_one_hot_out <= one_hot_val;
    end
  end

endmodule

