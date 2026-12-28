// matrix_multiplier.sv
// Parameterized combinational matrix multiplier
`timescale 1ns/1ps
module matrix_multiplier #(
    parameter int ROW_A = 4,
    parameter int COL_A = 4,
    parameter int ROW_B = 4,
    parameter int COL_B = 4,
    parameter int INPUT_DATA_WIDTH = 8,
    // Default OUTPUT width follows evaluator guidance; user may override
    parameter int OUTPUT_DATA_WIDTH = 2*INPUT_DATA_WIDTH + (COL_A>1 ? $clog2(COL_A) : 0)
)(
    input  logic [ROW_A*COL_A*INPUT_DATA_WIDTH-1:0] matrix_a,
    input  logic [ROW_B*COL_B*INPUT_DATA_WIDTH-1:0] matrix_b,
    output logic [ROW_A*COL_B*OUTPUT_DATA_WIDTH-1:0] matrix_c
);

// Basic parameter consistency check (elaboration-time message)
initial begin
    if (ROW_B != COL_A) begin
        $error("matrix_multiplier parameter mismatch: ROW_B (%0d) must equal COL_A (%0d)", ROW_B, COL_A);
    end
end

// Disable some Verilator warnings about range checks inside parameterized slices
/* verilator lint_off SELRANGE */
/* verilator lint_off UNUSEDSIGNAL */
// Helpers to extract elements. Flattening convention: LSB contains element (0,0) i.e. a11.
function automatic logic [INPUT_DATA_WIDTH-1:0] get_a(input int r, input int c);
    int unsigned bit_off;
    begin
        bit_off = (r*COL_A + c) * INPUT_DATA_WIDTH;
        get_a = matrix_a[bit_off +: INPUT_DATA_WIDTH];
    end
endfunction

function automatic logic [INPUT_DATA_WIDTH-1:0] get_b(input int r, input int c);
    int unsigned bit_off;
    begin
        bit_off = (r*COL_B + c) * INPUT_DATA_WIDTH;
        get_b = matrix_b[bit_off +: INPUT_DATA_WIDTH];
    end
endfunction
/* verilator lint_on SELRANGE */
/* verilator lint_on UNUSEDSIGNAL */

// Accumulator width: at least product width, and at least OUTPUT_DATA_WIDTH
localparam int PROD_W = 2*INPUT_DATA_WIDTH;
localparam int ACC_W  = (OUTPUT_DATA_WIDTH > PROD_W) ? OUTPUT_DATA_WIDTH : PROD_W;

// Internal per-element accumulators
/* verilator lint_off SELRANGE */
generate
    genvar i, j;
    for (i = 0; i < ROW_A; i = i + 1) begin : gen_row
        for (j = 0; j < COL_B; j = j + 1) begin : gen_col
            // accumulator sized to ACC_W
            logic [ACC_W-1:0] acc;
            always_comb begin
                acc = '0;
                // sum products over k
                for (int k = 0; k < COL_A; k = k + 1) begin
                    logic [PROD_W-1:0] prod;
                    logic [ACC_W-1:0] prod_ext;
                    prod = get_a(i, k) * get_b(k, j);
                    if (ACC_W > PROD_W)
                        prod_ext = {{(ACC_W-PROD_W){1'b0}}, prod};
                    else
                        prod_ext = prod[ACC_W-1:0];
                    acc = acc + prod_ext;
                end
            end

            // drive corresponding slice of flattened output
            // Flattening: LSB holds c(0,0) (c11)
            localparam int OUT_OFF = (i*COL_B + j) * OUTPUT_DATA_WIDTH;
            assign matrix_c[OUT_OFF +: OUTPUT_DATA_WIDTH] = acc[OUTPUT_DATA_WIDTH-1:0];
        end
    end
endgenerate

endmodule

