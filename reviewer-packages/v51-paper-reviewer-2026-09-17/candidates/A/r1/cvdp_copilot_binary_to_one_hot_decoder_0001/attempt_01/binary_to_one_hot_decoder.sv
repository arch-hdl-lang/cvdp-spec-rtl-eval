//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder.md
//! tags: [decoder, onehot, combinational]
//! refs:
//!   - "cvdp_copilot_binary_to_one_hot_decoder_0001"
//! ---
//!
//! Parameterized binary-to-one-hot decoder: converts a BINARY_WIDTH-bit
//! binary index into an OUTPUT_WIDTH-bit one-hot vector. If the index is
//! out of range (>= OUTPUT_WIDTH) the output is all-zero.
/// Parameterized binary-to-one-hot combinational decoder.
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  //! Combinational decoder: set the bit at `binary_in` when in range.
  // Drive the combinational output directly at module scope; resize the
  // index for a width-matched comparison to avoid Verilator width-expansion
  // warnings in generated SV.
  assign one_hot_out = OUTPUT_WIDTH'(binary_in) < OUTPUT_WIDTH ? (1 << binary_in) : 0;

endmodule

