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

  // Parameters
  // Output width sized to hold sums of COL_A products of two INPUT_DATA_WIDTH values
  // Ports: flattened row-major with element (r,c) at index (r*COL + c);
  // concatenation order places element index 0 at the least-significant bits.
  // (compile-time parameter constraint ensures ROW_B == COL_A)
  // temporary accumulator array for combinational accumulation
  logic [ROW_A * COL_B-1:0] [OUTPUT_DATA_WIDTH-1:0] accs;
  always_comb begin
    // compute each output element c[r][cb] = sum_{k=0..COL_A-1} a[r][k] * b[k][cb]
    for (int r = 0; r <= ROW_A; r++) begin
      for (int cb = 0; cb <= COL_B; cb++) begin
        // initialize accumulator for this output element
        accs[r * COL_B + cb] = 0;
        for (int k = 0; k <= COL_A; k++) begin
          // extract elements directly from flattened inputs and accumulate
          accs[r * COL_B + cb] = (($bits(accs[r * COL_B + cb]) > OUTPUT_DATA_WIDTH ? $bits(accs[r * COL_B + cb]) : OUTPUT_DATA_WIDTH))'(accs[r * COL_B + cb] + OUTPUT_DATA_WIDTH'(matrix_a[(r * COL_A + k) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH] * matrix_b[(k * COL_B + cb) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH]));
        end
        // write result into flattened output vector (LSB-first element ordering)
        matrix_c[(r * COL_B + cb) * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = accs[r * COL_B + cb];
      end
    end
  end

endmodule

