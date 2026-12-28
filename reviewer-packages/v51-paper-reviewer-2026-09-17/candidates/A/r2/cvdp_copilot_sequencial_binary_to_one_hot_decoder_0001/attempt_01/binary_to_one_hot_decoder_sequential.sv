//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder_sequential.md
//! tags: [decoder, onehot, sequential]
//! refs:
//!   - "CVDP problem: binary-to-one-hot sequential decoder"
//! ---
//!
//! Sequential binary-to-one-hot decoder. Samples i_binary_in on i_clk rising
//! and updates o_one_hot_out (registered, 1-cycle pipe) on the same edge.
/// Binary-to-one-hot sequential decoder.
module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic i_clk,
  input logic i_rstb,
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  function automatic logic [OUTPUT_WIDTH-1:0] binary_to_one_hot(input logic [BINARY_WIDTH-1:0] idx);
    logic [OUTPUT_WIDTH-1:0] one;
    one = OUTPUT_WIDTH'(1);
    binary_to_one_hot = one << idx;
  endfunction
  
  //! Samples input and produces a one-hot vector; out-of-range indices produce all-zeros.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_one_hot_out <= 0;
    end else begin
      // sample input and update registered output on the same clock edge
      o_one_hot_out <= binary_to_one_hot(i_binary_in);
    end
  end

endmodule

