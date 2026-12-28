// matrix_multiplier.sv
// Parameterized combinational matrix multiplier
module matrix_multiplier #(
    parameter int ROW_A = 4,
    parameter int COL_A = 4,
    parameter int ROW_B = 4,
    parameter int COL_B = 4,
    parameter int INPUT_DATA_WIDTH = 8,
    // OUTPUT_DATA_WIDTH is left parameterized by the evaluator; provide
    // a safe default able to hold sums of COL_A products of INPUT_DATA_WIDTH-bit
    // unsigned operands.
    parameter int OUTPUT_DATA_WIDTH = 2*INPUT_DATA_WIDTH + $clog2((COL_A>0)?COL_A:1)
) (
    input  logic [(ROW_A*COL_A*INPUT_DATA_WIDTH)-1:0] matrix_a,
    input  logic [(ROW_B*COL_B*INPUT_DATA_WIDTH)-1:0] matrix_b,
    output logic [(ROW_A*COL_B*OUTPUT_DATA_WIDTH)-1:0] matrix_c
);

// Internal unpacked arrays for easier indexed access. Packing order follows
// the spec examples: element at row r (0-based), col c (0-based) is located
// at bit offset ((r*COL)+c)*INPUT_DATA_WIDTH from LSB of the flattened vector.
wire [INPUT_DATA_WIDTH-1:0] A [0:ROW_A-1][0:COL_A-1];
wire [INPUT_DATA_WIDTH-1:0] B [0:ROW_B-1][0:COL_B-1];

genvar gi, gj;
generate
    for (gi = 0; gi < ROW_A; gi++) begin : gen_unpack_a_rows
        for (gj = 0; gj < COL_A; gj++) begin : gen_unpack_a_cols
            localparam int _a_off = ((gi*COL_A) + gj) * INPUT_DATA_WIDTH;
            assign A[gi][gj] = matrix_a[_a_off +: INPUT_DATA_WIDTH];
        end
    end

    for (gi = 0; gi < ROW_B; gi++) begin : gen_unpack_b_rows
        for (gj = 0; gj < COL_B; gj++) begin : gen_unpack_b_cols
            localparam int _b_off = ((gi*COL_B) + gj) * INPUT_DATA_WIDTH;
            assign B[gi][gj] = matrix_b[_b_off +: INPUT_DATA_WIDTH];
        end
    end
endgenerate

// Accumulator width must be large enough: use a local wider width that can
// hold COL_A products of INPUT_DATA_WIDTH x INPUT_DATA_WIDTH.
localparam int ACC_WIDTH = 2*INPUT_DATA_WIDTH + $clog2((COL_A>0)?COL_A:1);
localparam int PAD = ACC_WIDTH - 2*INPUT_DATA_WIDTH;

// Internal matrix of results
logic [OUTPUT_DATA_WIDTH-1:0] C [0:ROW_A-1][0:COL_B-1];

// Generate separate implementations depending on PAD to avoid width warnings
genvar ri, cj;
generate
    for (ri = 0; ri < ROW_A; ri++) begin : rows_gen
        for (cj = 0; cj < COL_B; cj++) begin : cols_gen
            logic [ACC_WIDTH-1:0] acc;
            if (PAD > 0) begin : pad_yes
                always_comb begin
                    acc = '0;
                    for (int k = 0; k < COL_A; k++) begin
                        logic [2*INPUT_DATA_WIDTH-1:0] prod;
                        prod = A[ri][k] * B[k][cj];
                        acc = acc + { {PAD{1'b0}}, prod };
                    end
                    C[ri][cj] = acc[OUTPUT_DATA_WIDTH-1:0];
                end
            end else begin : pad_no
                always_comb begin
                    acc = '0;
                    for (int k = 0; k < COL_A; k++) begin
                        logic [2*INPUT_DATA_WIDTH-1:0] prod;
                        prod = A[ri][k] * B[k][cj];
                        acc = acc + prod;
                    end
                    C[ri][cj] = acc[OUTPUT_DATA_WIDTH-1:0];
                end
            end
        end
    end
endgenerate

// Pack results back into flattened matrix_c with same ordering convention
// as inputs: element (r,c) maps to offset ((r*COL_B)+c)*OUTPUT_DATA_WIDTH from LSB
always_comb begin
    matrix_c = '0;
    for (int r = 0; r < ROW_A; r++) begin
        for (int c = 0; c < COL_B; c++) begin
            matrix_c[(((r*COL_B) + c) * OUTPUT_DATA_WIDTH) +: OUTPUT_DATA_WIDTH] = C[r][c];
        end
    end
end

endmodule
