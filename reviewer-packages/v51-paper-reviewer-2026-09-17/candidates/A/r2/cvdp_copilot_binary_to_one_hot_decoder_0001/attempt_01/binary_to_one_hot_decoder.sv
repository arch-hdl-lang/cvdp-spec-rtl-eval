//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder.md
//! tags: [decoder, onehot, combinational]
//! refs: []
//! ---
//!
//! Parameterized binary-to-one-hot combinational decoder. Converts a
//! BINARY_WIDTH-bit binary index into an OUTPUT_WIDTH-bit one-hot vector.
/// Combinational binary-to-one-hot decoder.
///
/// Produces a one-hot vector with the bit at `binary_in` set when
/// `binary_in` is in range [0, OUTPUT_WIDTH). If out-of-range, the
/// output is all zeros.
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] base;
  //! Combinational shift-based decode. A left-shift of a sized `1`
  //! by `binary_in` produces the one-hot vector; shifts that exceed
  //! the vector width will produce zero in the generated SystemVerilog.
  assign base = OUTPUT_WIDTH'(1);
  assign one_hot_out = base << binary_in;

endmodule

