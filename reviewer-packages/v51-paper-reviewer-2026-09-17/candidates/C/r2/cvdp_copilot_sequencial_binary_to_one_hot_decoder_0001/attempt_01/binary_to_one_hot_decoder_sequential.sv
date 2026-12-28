/// binary_to_one_hot_decoder_sequential.arch
/// Parameterized sequential binary-to-one-hot decoder.
module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  input logic i_clk,
  input logic i_rstb,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  // Registered state holds the one-hot vector. Async active-low reset -> all zeros.
  logic [OUTPUT_WIDTH-1:0] state_r;
  // Output reflects the registered state (visible the same cycle the register updates).
  assign o_one_hot_out = state_r;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      state_r <= 0;
    end else begin
      // Sample input at the rising edge and update the one-hot state the same edge.
      // onehot(index) width is inferred from the destination (state_r); if index >= OUTPUT_WIDTH
      // the result will be all zeros, matching the safe/invalid-input behavior.
      state_r <= (1 << i_binary_in);
    end
  end

endmodule

