// binary_to_one_hot_decoder.sv
// Parameterized binary to one-hot decoder
module binary_to_one_hot_decoder #(
    parameter int BINARY_WIDTH = 5,
    parameter int OUTPUT_WIDTH = 32
) (
    input  logic [BINARY_WIDTH-1:0] binary_in,
    output logic [OUTPUT_WIDTH-1:0] one_hot_out
);

    // Suppress width-expansion lint for intentional sizing conversions
    // verilator lint_off WIDTHEXPAND
    always_comb begin
        int unsigned idx;
        idx = $unsigned(binary_in);
        one_hot_out = '0;
        if (idx < OUTPUT_WIDTH) begin
            one_hot_out[idx] = 1'b1;
        end
    end
    // verilator lint_on WIDTHEXPAND

endmodule
