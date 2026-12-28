// binary_to_one_hot_decoder.arch
// Parameterized binary-to-one-hot decoder (combinational)
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] decoded;
  // localize the top index for a clear inclusive loop bound
  // no internal index parameter required
  // Binary input to decode
  // One-hot encoded output; combinational
  // Combinational one-hot decode. The 'onehot' helper is sized to OUTPUT_WIDTH so
  // shifting by an out-of-range index produces zero as required.
  assign decoded = (1 << binary_in);
  assign one_hot_out = decoded;

endmodule

