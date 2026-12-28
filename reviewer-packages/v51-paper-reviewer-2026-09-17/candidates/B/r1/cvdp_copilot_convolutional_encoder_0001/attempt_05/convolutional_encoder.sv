// Convolutional encoder with K=3, g1=111, g2=101
module convolutional_encoder (
    input  logic clk,
    input  logic rst,       // asynchronous, active high
    input  logic data_in,
    output logic encoded_bit1,
    output logic encoded_bit2
);

    // Use two registers to hold the previous two input bits:
    // prev1 = u[n-1], prev2 = u[n-2]. On each rising clock we sample the
    // current input and produce registered outputs v1/v2 where
    // v1 = u[n] ^ u[n-1] ^ u[n-2] and v2 = u[n] ^ u[n-2]. Reset is
    // asynchronous active-high as required by the specification.
    logic prev1, prev2;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            prev1 <= 1'b0;
            prev2 <= 1'b0;
            encoded_bit1 <= 1'b0;
            encoded_bit2 <= 1'b0;
        end else begin
            // compute outputs using current input and stored history
            encoded_bit1 <= data_in ^ prev1 ^ prev2; // g1 = 111
            encoded_bit2 <= data_in ^ prev2;         // g2 = 101

            // shift history: prev2 <= prev1, prev1 <= current input
            prev2 <= prev1;
            prev1 <= data_in;
        end
    end

endmodule
