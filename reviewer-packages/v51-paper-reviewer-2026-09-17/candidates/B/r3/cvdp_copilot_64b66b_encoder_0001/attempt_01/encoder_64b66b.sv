// 64b/66b encoder - pure data encoding only
module encoder_64b66b (
    input        clk_in,
    input        rst_in, // active-high asynchronous reset
    input  [63:0] encoder_data_in,
    input  [7:0]  encoder_control_in,
    output reg [65:0] encoder_data_out
);

// Output register; asynchronous reset, one-cycle latency
always @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
        encoder_data_out <= 66'b0;
    end else begin
        if (encoder_control_in == 8'b00000000)
            encoder_data_out <= {2'b01, encoder_data_in};
        else
            encoder_data_out <= {2'b10, 64'b0};
    end
end

endmodule
