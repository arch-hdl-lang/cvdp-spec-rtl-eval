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
  parameter int OUTPUT_DATA_WIDTH = 2 * INPUT_DATA_WIDTH + $clog2(COL_A),
  localparam int IDX_W_A = $clog2(ROW_A * COL_A + 1),
  localparam int IDX_W_B = $clog2(ROW_B * COL_B + 1),
  localparam int IDX_W_C = $clog2(ROW_A * COL_B + 1)
) (
  input logic [ROW_A * COL_A * INPUT_DATA_WIDTH-1:0] matrix_a,
  input logic [ROW_B * COL_B * INPUT_DATA_WIDTH-1:0] matrix_b,
  output logic [ROW_A * COL_B * OUTPUT_DATA_WIDTH-1:0] matrix_c
);

  // default sized to hold products and summed accumulation across COL_A terms
  // Flattened input vectors: LSB holds element (row=0,col=0), MSB holds last element
  // index widths for flat element indexing (separate per-matrix to avoid wrap)
  // Internal storage for computed elements as a flat vector indexed by idx = r*COL_B + c
  logic [OUTPUT_DATA_WIDTH-1:0] c_elems [ROW_A * COL_B-1:0];
  // temporary wires used inside unrolled loops (declare here; assigned in comb)
  logic [IDX_W_C-1:0] idx_w;
  logic [IDX_W_A-1:0] a_idx_w;
  logic [IDX_W_B-1:0] b_idx_w;
  logic [INPUT_DATA_WIDTH-1:0] a_elem_w;
  logic [INPUT_DATA_WIDTH-1:0] b_elem_w;
  logic [INPUT_DATA_WIDTH * 2-1:0] prod_w;
  logic [OUTPUT_DATA_WIDTH-1:0] prod_ext_w;
  // combinational computation
  always_comb begin
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        idx_w = r * COL_B + c;
        // initialize accumulation for this element
        c_elems[idx_w] = 0;
        for (int k = 0; k <= COL_A - 1; k++) begin
          // compute indices into flattened inputs
          a_idx_w = r * COL_A + k;
          b_idx_w = k * COL_B + c;
          // extract elements
          a_elem_w = matrix_a[a_idx_w * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
          b_elem_w = matrix_b[b_idx_w * INPUT_DATA_WIDTH +: INPUT_DATA_WIDTH];
          // multiply and widen then accumulate
          prod_w = ($bits(a_elem_w) > $bits(b_elem_w) ? $bits(a_elem_w) : $bits(b_elem_w))'(a_elem_w * b_elem_w);
          prod_ext_w = OUTPUT_DATA_WIDTH'($unsigned(prod_w));
          c_elems[idx_w] = c_elems[idx_w] + prod_ext_w;
        end
      end
    end
    // pack computed elements back into flattened matrix_c
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        idx_w = r * COL_B + c;
        matrix_c[idx_w * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = c_elems[idx_w];
      end
    end
  end

endmodule

