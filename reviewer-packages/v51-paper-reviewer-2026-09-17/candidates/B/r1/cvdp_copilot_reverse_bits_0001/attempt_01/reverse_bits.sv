// reverse_bits.sv
// Combinational module to reverse bits of a 32-bit input
// top-level module: reverse_bits

module reverse_bits (
    input  logic [31:0] num_in,
    output logic [31:0] num_out
);

    // Generate bit-reverse mapping: num_out[i] = num_in[31-i]
    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : gen_rev
            assign num_out[i] = num_in[31 - i];
        end
    endgenerate

endmodule
