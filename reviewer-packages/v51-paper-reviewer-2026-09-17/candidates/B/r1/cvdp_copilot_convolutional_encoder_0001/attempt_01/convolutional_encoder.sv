// Convolutional encoder with K=3, g1=111, g2=101
module convolutional_encoder (
    input clk,
    input rst,       // asynchronous, active high
    input data_in,
    output reg encoded_bit1,
    output reg encoded_bit2
);

    // memory: m[0] = previous input (1 clock delay), m[1] = previous-previous
    reg [1:0] m;

    // Asynchronous reset, outputs registered synchronously with clock
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            m <= 2'b00;
            encoded_bit1 <= 1'b0;
            encoded_bit2 <= 1'b0;
        end else begin
            // g1 = 111 -> xor of current input and both memory bits
            encoded_bit1 <= data_in ^ m[0] ^ m[1];
            // g2 = 101 -> xor of current input and m[1]
            encoded_bit2 <= data_in ^ m[1];
            // shift: newest input enters m[0], previous m[0] moves to m[1]
            m <= {data_in, m[0]};
        end
    end

endmodule
