//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder_sequential.md
//! tags: [decoder, onehot, sequential]
//! refs: []
//! ---
//!
//! Sequential binary-to-one-hot decoder: samples a binary input on the
//! rising edge of i_clk and updates the registered one-hot output on the same edge.
/// Sequential binary-to-one-hot decoder.
///
/// Samples i_binary_in on the rising edge of i_clk and produces a registered
/// one-hot vector on o_one_hot_out. Active-low asynchronous reset clears the
/// output to all zeros.
module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic i_clk,
  input logic i_rstb,
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  //! Implementation notes:
  //! - o_reg holds the registered one-hot value; it is asynchronously reset by i_rstb.
  logic [OUTPUT_WIDTH-1:0] o_reg;
  assign o_one_hot_out = o_reg;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_reg <= 0;
    end else begin
      // If the sampled binary index is within OUTPUT_WIDTH, set that bit; otherwise clear.
      if (OUTPUT_WIDTH'(i_binary_in) < OUTPUT_WIDTH) begin
        o_reg <= OUTPUT_WIDTH'(1) << i_binary_in;
      end else begin
        o_reg <= 0;
      end
    end
  end

endmodule

