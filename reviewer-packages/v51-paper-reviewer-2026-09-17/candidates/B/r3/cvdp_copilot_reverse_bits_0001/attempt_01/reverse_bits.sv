// reverse_bits.sv
// Combinational 32-bit bit-reversal
module reverse_bits (
    input  wire [31:0] num_in,
    output wire [31:0] num_out
);

    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : gen_rev
            // Map input bit i to output bit 31-i
            assign num_out[31 - i] = num_in[i];
        end
    endgenerate

endmodule
