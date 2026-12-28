// binary_to_one_hot_decoder.sv
// Parameterized combinational binary -> one-hot decoder
module binary_to_one_hot_decoder
#(
    parameter int BINARY_WIDTH = 5,
    parameter int OUTPUT_WIDTH = 32
)
(
    input  logic [BINARY_WIDTH-1:0] binary_in,
    output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

    // Generate one-hot output: set bit i when binary_in equals i.
    // If binary_in does not match any valid index (>= OUTPUT_WIDTH), all outputs remain 0.
    genvar i;
    generate
        for (i = 0; i < OUTPUT_WIDTH; i = i + 1) begin : gen_one_hot
            assign one_hot_out[i] = (binary_in == i);
        end
    endgenerate

endmodule
