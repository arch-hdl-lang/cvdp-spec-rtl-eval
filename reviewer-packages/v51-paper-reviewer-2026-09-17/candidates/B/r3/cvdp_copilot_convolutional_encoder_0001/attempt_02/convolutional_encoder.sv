// Convolutional encoder with constraint length K=3
// Generator polynomials: g1 = 111 (x^2 + x + 1), g2 = 101 (x^2 + 1)
module convolutional_encoder (
    input clk,
    input rst, // asynchronous active-high reset
    input data_in,
    output reg encoded_bit1,
    output reg encoded_bit2
);

    // 2-bit shift register holding the two previous input bits:
    // shift_reg[1] = most-recent previous bit (prev1)
    // shift_reg[0] = older previous bit (prev2)
    logic [1:0] shift_reg;

    // next state and outputs
    wire [1:0] next_shift;
    wire next_enc1, next_enc2;

    // next shift: newest becomes data_in, previous prev1 moves to prev2
    // shift_reg mapping: {prev1, prev2} = {shift_reg[1], shift_reg[0]}
    assign next_shift = {data_in, shift_reg[1]};
    // For K=3, bits are [data_in, prev1, prev2] = {data_in, shift_reg[1], shift_reg[0]}
    // g1 = 111 -> XOR of data_in, prev1, prev2
    assign next_enc1 = data_in ^ shift_reg[1] ^ shift_reg[0];
    // g2 = 101 -> XOR of data_in and prev2
    assign next_enc2 = data_in ^ shift_reg[0];

    // Synchronous update with asynchronous reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            shift_reg      <= 2'b00;
            encoded_bit1   <= 1'b0;
            encoded_bit2   <= 1'b0;
        end else begin
            shift_reg      <= next_shift;
            encoded_bit1   <= next_enc1;
            encoded_bit2   <= next_enc2;
        end
    end

endmodule
