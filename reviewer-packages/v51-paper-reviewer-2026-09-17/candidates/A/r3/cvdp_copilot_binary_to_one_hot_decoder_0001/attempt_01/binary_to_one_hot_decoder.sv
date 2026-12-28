//! ---
//! spec_md: doc/specs/binary_to_one_hot_decoder.md
//! tags: [decoder, onehot, combinational]
//! ---
//!
//! Combinational binary-to-one-hot decoder with parameterized input and output widths.
/// Combinational binary-to-one-hot decoder.
///
/// Produces a one-hot vector of width OUTPUT_WIDTH with the bit at `binary_in` set
/// when `binary_in` is in range [0, OUTPUT_WIDTH). If out-of-range, the output is 0.
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  //! Implementation notes:
  //! - Purely combinational: output follows binary_in changes.
  //! - When binary_in >= OUTPUT_WIDTH, outputs are all zeros.
  // build the one-hot vector procedurally to avoid width-expansion lint
  logic [OUTPUT_WIDTH-1:0] _w;
  assign one_hot_out = _w;
  always_comb begin
    for (int i = 0; i <= OUTPUT_WIDTH - 1; i++) begin
      _w[i] = binary_in == BINARY_WIDTH'(i);
    end
  end

endmodule

