//! ---
//! spec_md: doc/specs/matrix_multiplier.md
//! tags: [matrix, multiplier, combinational]
//! ---
//!
//! Parameterized combinational matrix multiplier. Multiplies matrix_a (ROW_A x COL_A)
//! with matrix_b (ROW_B x COL_B). Flattening follows the convention in the problem
//! statement: the element with smallest row/col indices (e.g. a11) is at the LSB.
/// Parameterized combinational matrix multiplier.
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

  // default sized to hold products and summed accumulation across COL_A terms
  // Flattened input vectors: LSB holds element (row=0,col=0), MSB holds last element
  // Internal storage for computed elements (combinational wires)
  logic [ROW_A-1:0][COL_B-1:0] [OUTPUT_DATA_WIDTH-1:0] c_elems;
  always_comb begin
    // compute each output element c[r][c] = sum_k a[r,k] * b[k,c]
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        // initialize accumulation
        c_elems[r][c] = 0;
        for (int k = 0; k <= COL_A - 1; k++) begin
          // extract elements directly from flattened inputs and multiply; hoisting
          // ensures correct SV generation when the select base is an expression.
          c_elems[r][c] = c_elems[r][c] + OUTPUT_DATA_WIDTH'($unsigned((($bits(matrix_a[(r * COL_A + k) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH])) + ($bits(matrix_b[(k * COL_B + c) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH])))'(matrix_a[(r * COL_A + k) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH] * matrix_b[(k * COL_B + c) * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH])));
        end
      end
    end
    // pack computed elements back into flattened matrix_c
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        // LSB element mapping: element (0,0) → LSB; matches problem flattening example
        matrix_c[(r * COL_B + c) * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = c_elems[r][c];
      end
    end
  end

endmodule

