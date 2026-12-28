// 64b/66b encoder - pure data encoding only
module encoder_64b66b (
    input  logic        clk_in,
    input  logic        rst_in, // active-high asynchronous reset
    input  logic [63:0] encoder_data_in,
    input  logic [7:0]  encoder_control_in,
    output logic [65:0] encoder_data_out
);

// Combinational next output
logic [65:0] next_out;

always_comb begin
    if (encoder_control_in == 8'b00000000) begin
        // All octets are data: sync header 2'b01, pass data
        next_out = {2'b01, encoder_data_in};
    end else begin
        // Control characters present: not supported, output sync 2'b10 and zeroed payload
        next_out = {2'b10, 64'h0};
    end
end

// Registered output with asynchronous active-high reset
always_ff @(posedge clk_in or posedge rst_in) begin
    if (rst_in) begin
        encoder_data_out <= '0;
    end else begin
        encoder_data_out <= next_out;
    end
end

endmodule
