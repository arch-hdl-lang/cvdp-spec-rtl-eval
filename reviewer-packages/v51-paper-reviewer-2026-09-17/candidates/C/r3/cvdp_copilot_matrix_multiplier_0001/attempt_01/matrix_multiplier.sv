// Parameterized combinational matrix multiplier in ARCH HDL
module matrix_multiplier #(
  parameter int ROW_A = 4,
  parameter int COL_A = 4,
  parameter int ROW_B = 4,
  parameter int COL_B = 4,
  parameter int INPUT_DATA_WIDTH = 8,
  parameter int OUTPUT_DATA_WIDTH = 2 * INPUT_DATA_WIDTH + $clog2(COL_A)
) (
  input logic [ROW_A * COL_A * INPUT_DATA_WIDTH-1:0] matrix_a,
  input logic [ROW_B * COL_B * INPUT_DATA_WIDTH-1:0] matrix_b,
  output logic [ROW_A * COL_B * OUTPUT_DATA_WIDTH-1:0] matrix_c
);

  // ensure multiplication compatibility
  // Internal flat output word we will drive combinationally, then assign to port
  logic [ROW_A * COL_B * OUTPUT_DATA_WIDTH-1:0] out_flat;
  // Per-element accumulator storage (written in comb)
  logic [ROW_A * COL_B-1:0] [OUTPUT_DATA_WIDTH-1:0] accs;
  always_comb begin
    // Compute each output element C[i,j] = sum_k A[i,k] * B[k,j]
    for (int i = 0; i <= ROW_A - 1; i++) begin
      for (int j = 0; j <= COL_B - 1; j++) begin
        // flattened position matching spec (rows desc, cols desc)
        // initialize accumulator to zero (typed by context)
        accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)] = 0;
        for (int k = 0; k <= COL_A - 1; k++) begin
          // positions in the flattened input words (rows desc, cols desc)
          // element A[i,k]
          accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)] = (($bits(accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)]) > OUTPUT_DATA_WIDTH ? $bits(accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)]) : OUTPUT_DATA_WIDTH))'(accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)] + OUTPUT_DATA_WIDTH'(matrix_a[(((ROW_A - 1) - i) * COL_A + ((COL_A - 1) - k)) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH] * matrix_b[(((ROW_B - 1) - k) * COL_B + ((COL_B - 1) - j)) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH]));
        end
        // prod = A[i,k] * B[k,j], resized to OUTPUT_DATA_WIDTH
        // place accumulator into the correct slice of the flat output word
        out_flat[(((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)) * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = accs[((ROW_A - 1) - i) * COL_B + ((COL_B - 1) - j)];
      end
    end
    // drive the module output with the computed flat word
    matrix_c = out_flat;
  end

endmodule

