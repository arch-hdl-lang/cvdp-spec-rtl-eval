// Parameterized binary to one-hot decoder
module binary_to_one_hot_decoder #(
    parameter int BINARY_WIDTH = 5,
    parameter int OUTPUT_WIDTH = 32
) (
    input  logic [BINARY_WIDTH-1:0] binary_in,
    output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

    // Combinational generation of one-hot output.
    // If binary_in is out of range (>= OUTPUT_WIDTH), output is zero.
    always_comb begin
        one_hot_out = '0;
        // Comparison may widen binary_in to match the parameter width.
        /* verilator lint_off WIDTHEXPAND */
        if (binary_in < OUTPUT_WIDTH)
            one_hot_out[binary_in] = 1'b1;
        /* verilator lint_on WIDTHEXPAND */
    end

endmodule
