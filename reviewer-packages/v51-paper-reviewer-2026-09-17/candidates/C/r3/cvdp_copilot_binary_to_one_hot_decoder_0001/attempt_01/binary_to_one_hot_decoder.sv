// Parameterized binary-to-one-hot decoder
// - BINARY_WIDTH: width of binary input
// - OUTPUT_WIDTH: width of one-hot output (may be smaller than 2^BINARY_WIDTH; out-of-range inputs produce zero)
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] _max_idx;
  logic [OUTPUT_WIDTH-1:0] _in_ext;
  // Ports
  // typed intermediates at module scope (wires) to avoid in-block `let` errors
  assign _max_idx = OUTPUT_WIDTH;
  assign _in_ext = OUTPUT_WIDTH'(binary_in);
  // Combinational: produce a one-hot vector when the index is in range; otherwise all zeros.
  assign one_hot_out = _in_ext < _max_idx ? OUTPUT_WIDTH'((1 << binary_in)) : 0;

endmodule

// `onehot(x)` produces 1 << x; resize to OUTPUT_WIDTH so width is explicit.
