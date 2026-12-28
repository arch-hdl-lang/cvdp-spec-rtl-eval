// Parameterized combinational matrix multiplier
module matrix_multiplier #(
    parameter int ROW_A = 4,
    parameter int COL_A = 4,
    parameter int ROW_B = 4,
    parameter int COL_B = 4,
    parameter int INPUT_DATA_WIDTH = 8,
    // recommended evaluated width: 2*INPUT_DATA_WIDTH + ceil(log2(COL_A))
    parameter int OUTPUT_DATA_WIDTH = 2*INPUT_DATA_WIDTH + $clog2(COL_A)
) (
    input  logic [(ROW_A*COL_A*INPUT_DATA_WIDTH)-1:0] matrix_a,
    input  logic [(ROW_B*COL_B*INPUT_DATA_WIDTH)-1:0] matrix_b,
    output logic [(ROW_A*COL_B*OUTPUT_DATA_WIDTH)-1:0] matrix_c
);

// compile-time check: matrix multiplication compatibility
generate
    if (COL_A != ROW_B) begin : gen_param_check
        initial begin
            $fatal(1, "matrix_multiplier parameter error: COL_A (%0d) must equal ROW_B (%0d)", COL_A, ROW_B);
        end
    end
endgenerate

// helper functions to extract elements (row-major, element(0,0) at LSB)
function automatic logic [INPUT_DATA_WIDTH-1:0] a_elem(input int r, input int c);
    int idx;
    begin
        idx = r*COL_A + c;
        a_elem = matrix_a[idx*INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
    end
endfunction

function automatic logic [INPUT_DATA_WIDTH-1:0] b_elem(input int r, input int c);
    int idx;
    begin
        idx = r*COL_B + c;
        b_elem = matrix_b[idx*INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
    end
endfunction

// combinational multiply-accumulate
integer i, j, k, out_idx;
/* verilator lint_off WIDTHEXPAND */
always_comb begin
    // default output
    matrix_c = '0;

    for (i = 0; i < ROW_A; i = i + 1) begin
        for (j = 0; j < COL_B; j = j + 1) begin
            logic [OUTPUT_DATA_WIDTH-1:0] acc;
            acc = '0;
            for (k = 0; k < COL_A; k = k + 1) begin
                logic [2*INPUT_DATA_WIDTH-1:0] prod;
                logic [OUTPUT_DATA_WIDTH-1:0] term;
                prod = a_elem(i,k) * b_elem(k,j);
                term = prod; // zero-extend to accumulator width
                acc = acc + term;
            end
            out_idx = i*COL_B + j;
            matrix_c[out_idx*OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = acc;
        end
    end
end
/* verilator lint_on WIDTHEXPAND */

endmodule
