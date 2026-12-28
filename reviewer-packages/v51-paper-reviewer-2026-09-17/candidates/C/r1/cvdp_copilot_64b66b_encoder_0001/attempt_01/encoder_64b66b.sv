// 64b/66b encoder (pure-data encoding only)
// - Inputs: clk_in, rst_in (async active-high), encoder_data_in[63:0], encoder_control_in[7:0]
// - Output: encoder_data_out[65:0] (2-bit sync header MSBs + 64-bit payload)
// - Behavior: one-cycle registered output. If encoder_control_in == 8'b00000000,
//     output = {2'b01, encoder_data_in}; otherwise output = {2'b10, 64'b0}.
module encoder_64b66b (
  input logic clk_in,
  input logic rst_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  output logic [65:0] encoder_data_out
);

  // 1-cycle registered output as required by the spec
  // Registered update: evaluate control at clock edge; output available next cycle
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      if (encoder_control_in == 0) begin
        encoder_data_out <= {2'd1, encoder_data_in};
      end else begin
        encoder_data_out <= {2'd2, 64'd0};
      end
    end
  end

endmodule

