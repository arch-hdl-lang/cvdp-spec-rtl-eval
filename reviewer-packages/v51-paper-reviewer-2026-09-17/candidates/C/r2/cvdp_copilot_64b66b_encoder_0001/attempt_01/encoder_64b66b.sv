module encoder_64b66b (
  input logic clk_in,
  input logic rst_in,
  input logic [63:0] encoder_data_in,
  input logic [7:0] encoder_control_in,
  output logic [65:0] encoder_data_out
);

  // Top-level 64b/66b encoder: when control==8'b0 -> sync=2'b01, pass data;
  // otherwise sync=2'b10 and payload=0. Output latency: 1 cycle. Async active-high reset.
  // 66-bit registered output with 1-cycle latency, reset -> 0
  // Next-cycle encoded value (combinational) to drive the registered output
  logic [65:0] enc_next;
  always_comb begin
    if (encoder_control_in == 8'd0) begin
      enc_next = {2'd1, encoder_data_in};
    end else begin
      enc_next = {2'd2, 64'd0};
    end
  end
  // Use the clocked domain for the 1-cycle output latency
  always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
      encoder_data_out <= 0;
    end else begin
      encoder_data_out <= enc_next;
    end
  end

endmodule

