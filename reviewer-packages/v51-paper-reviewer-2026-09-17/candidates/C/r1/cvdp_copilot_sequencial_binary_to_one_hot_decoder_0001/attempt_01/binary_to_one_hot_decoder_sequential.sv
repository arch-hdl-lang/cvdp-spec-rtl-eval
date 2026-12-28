// Sequential binary-to-one-hot decoder in ARCH HDL
// Samples i_binary_in on the rising edge of i_clk and updates a registered
// one-hot output o_one_hot_out on the same rising edge. Asynchronous active-low
// reset i_rstb clears the output to zero.
module binary_to_one_hot_decoder_sequential #(
  parameter int BINARY_WIDTH = 5,
  parameter int OUTPUT_WIDTH = 32
) (
  input logic [BINARY_WIDTH-1:0] i_binary_in,
  input logic i_clk,
  input logic i_rstb,
  output logic [OUTPUT_WIDTH-1:0] o_one_hot_out
);

  logic [OUTPUT_WIDTH-1:0] idx;
  // Inputs
  // Registered one-hot output (1-cycle registered output / pipe_reg<...,1>)
  // Combinational helper: zero-extend the binary index to the output width to
  // avoid narrow-vs-wide comparison warnings in downstream tools.
  assign idx = OUTPUT_WIDTH'($unsigned(i_binary_in));
  // Sequential domain: sample input and update output on rising edge of i_clk.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_one_hot_out <= 0;
    end else begin
      // Guard: if the sampled index is within OUTPUT_WIDTH, produce one-hot; else clear.
      if (idx < OUTPUT_WIDTH) begin
        o_one_hot_out <= (1 << i_binary_in);
      end else begin
        o_one_hot_out <= 0;
      end
    end
  end

endmodule

