/// Binary-to-one-hot decoder
/// Converts an N-bit binary value into a one-hot vector of width OUTPUT_WIDTH.
/// If binary_in >= OUTPUT_WIDTH the output is all-zero.
module binary_to_one_hot_decoder #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] binary_in,
  output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] zero;
  logic [OUTPUT_WIDTH-1:0] idx_u;
  // public parameters (exported for instantiation/configuration)
  // typed zero literal sized to the output width (explicit as required by ARCH literals)
  assign zero = 0;
  // widen the input to the output width for safe comparisons and onehot generation
  assign idx_u = OUTPUT_WIDTH'(binary_in);
  // combinational decode: if index is in-range, produce 1 << index; else all zeros.
  always_comb begin
    if (idx_u >= OUTPUT_WIDTH) begin
      one_hot_out = zero;
    end else begin
      one_hot_out = (1 << binary_in);
    end
  end

endmodule

