// Convolutional encoder with K=3, g1=111, g2=101
module convolutional_encoder (
    input  logic clk,
    input  logic rst,       // asynchronous, active high
    input  logic data_in,
    output logic encoded_bit1,
    output logic encoded_bit2
);

    // memory: m[0] = previous input (u[n-1]), m[1] = previous-previous (u[n-2])
    logic [1:0] m;

    // Asynchronous reset for state. The shift register holds the last two
    // sampled input bits; outputs are derived combinationally from the
    // current input and the stored history so that encoded bits reflect the
    // polynomial taps for each input bit. On reset outputs are forced low per
    // specification.
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            m <= 2'b00;
        end else begin
            // shift: store newest input as m[0] (u[n]) for the next cycle's
            // "previous" value; previous m[0] becomes m[1]. This yields
            // next-state m = {m[0], data_in} so that before the clock edge
            // m still represents {u[n-1], u[n-2]} for combinational encoding.
            m <= {m[0], data_in};
        end
    end

    // Generator polynomials:
    // g1 = 111 -> encoded_bit1 = u[n] ^ u[n-1] ^ u[n-2]
    // g2 = 101 -> encoded_bit2 = u[n] ^ u[n-2]
    // When reset asserted, force outputs to 0.
    assign encoded_bit1 = rst ? 1'b0 : (data_in ^ m[0] ^ m[1]);
    assign encoded_bit2 = rst ? 1'b0 : (data_in ^ m[1]);

endmodule
