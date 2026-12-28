module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  input logic i_clk,
  input logic i_rstb,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  // Parameterized sequential binary-to-one-hot decoder.
  // Samples i_binary_in on the rising edge of i_clk and updates a registered
  // one-hot output. Asynchronous active-low reset i_rstb clears the output.
  // Registered output (1-cycle pipe) holding the one-hot state. Reset value = 0.
  // Sequential logic: on rising edge sample input and write decoded one-hot into the output register.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_one_hot_out <= 0;
    end else begin
      // Compute a one-hot of the sampled input, but guard against out-of-range indices.
      // Zero-extend the index to a safe literal width for the comparison to avoid
      // cross-width warnings from downstream SV tools.
      o_one_hot_out <= 32'($unsigned(i_binary_in)) < OUTPUT_WIDTH ? (1 << i_binary_in) : 0;
    end
  end

endmodule

