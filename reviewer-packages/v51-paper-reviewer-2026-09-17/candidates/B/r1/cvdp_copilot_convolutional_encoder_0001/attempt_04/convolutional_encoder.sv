// Convolutional encoder with K=3, g1=111, g2=101
module convolutional_encoder (
    input  logic clk,
    input  logic rst,       // asynchronous, active high
    input  logic data_in,
    output logic encoded_bit1,
    output logic encoded_bit2
);

    // 3-bit shift register holds the current and previous two input bits.
    // sr[0] = newest (u[n]), sr[1] = u[n-1], sr[2] = u[n-2].
    logic [2:0] sr;

    // Registered encoded outputs. Use asynchronous active-high reset to clear
    // both the internal shift register and the outputs as required by the
    // specification.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sr <= 3'b000;
            encoded_bit1 <= 1'b0;
            encoded_bit2 <= 1'b0;
        end else begin
            // shift in the newest sample (data_in) and compute encoded bits
            // based on the current input and the two previous bits. Using
            // non-overlapping reads of sr (sr[1], sr[2]) here yields:
            // encoded_bit1 = u[n] ^ u[n-1] ^ u[n-2]
            // encoded_bit2 = u[n] ^ u[n-2]
            encoded_bit1 <= data_in ^ sr[1] ^ sr[2];
            encoded_bit2 <= data_in ^ sr[2];
            // new shift register: {u[n], u[n-1], u[n-2]} <= {data_in, sr[0], sr[1]}
            sr <= {data_in, sr[0], sr[1]};
        end
    end

endmodule
