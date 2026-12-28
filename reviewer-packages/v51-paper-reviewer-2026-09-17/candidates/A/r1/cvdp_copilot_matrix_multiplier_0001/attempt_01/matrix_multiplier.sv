//! ---
//! spec_md: doc/specs/matrix_multiplier.md
//! tags: [matrix, multiplier, combinational]
//! ---
//!
//! Combinational, parameterized matrix multiplier. Multiplies matrix_a (ROW_A x COL_A)
//! with matrix_b (ROW_B x COL_B) producing matrix_c (ROW_A x COL_B). All elements are
//! unsigned integers; inputs are flattened LSB-first as described in the problem statement.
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

  function automatic logic [OUTPUT_DATA_WIDTH-1:0] compute_cell(input logic [31:0] r, input logic [31:0] c);
    logic [OUTPUT_DATA_WIDTH-1:0] acc;
    logic [31:0] idx_a;
    logic [INPUT_DATA_WIDTH-1:0] a_val;
    logic [31:0] idx_b;
    logic [INPUT_DATA_WIDTH-1:0] b_val;
    logic [2 * INPUT_DATA_WIDTH-1:0] prod;
    logic [OUTPUT_DATA_WIDTH-1:0] prod_ext;
    acc = 0;
    for (int k = 0; k <= COL_A - 1; k++) begin
      idx_a = r * COL_A + k;
      a_val = matrix_a[idx_a * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
      idx_b = k * COL_B + c;
      b_val = matrix_b[idx_b * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
      prod = $unsigned(a_val) * $unsigned(b_val);
      prod_ext = OUTPUT_DATA_WIDTH'($unsigned(prod));
      acc = acc + prod_ext;
    end
    compute_cell = acc;
  endfunction
  
  // OUTPUT_DATA_WIDTH default sized to hold sum-of-products: 2*INPUT_DATA_WIDTH + ceil(log2(COL_A))
  // Flattened packed inputs/outputs: element (r,c) occupies bits [((r*NC + c)+1)*W -1 : ((r*NC + c))*W]
  // Helper function: compute a single output cell (r,c) as sum_k a[r,k] * b[k,c]
  // Use 32-bit indices to match loop iterator widths emitted by the compiler.
  // extend product to accumulator width before adding
  always_comb begin
    // compute every element and pack into the flattened output (LSB = element (0,0))
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        matrix_c[(r * COL_B + c) * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = compute_cell(r, c);
      end
    end
  end

endmodule

