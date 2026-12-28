// 64b/66b encoder: supports pure-data encoding only
// - Inputs: clk_in, rst_in (async high), encoder_data_in[63:0], encoder_control_in[7:0]
// - Output: encoder_data_out[65:0] (2-bit sync header MSBs + 64-bit payload), 1-cycle latency
module encoder_64b66b (
  input logic clk_in,
  input logic rst_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  output logic [65:0] encoder_data_out
);

  logic [65:0] encoded_next;
  // 1-cycle registered output; reset => 0 when rst_in asserted
  // Combinational next-value for the 66-bit encoded word
  assign encoded_next = encoder_control_in == 8'd0 ? {2'd1, encoder_data_in} : {2'd2, 64'd0};
  // Register the output with one-cycle latency
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      encoder_data_out <= encoded_next;
    end
  end

endmodule

