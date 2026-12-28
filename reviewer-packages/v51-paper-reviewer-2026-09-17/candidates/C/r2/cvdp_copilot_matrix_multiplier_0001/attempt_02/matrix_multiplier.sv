/// Matrix multiplier: combinational, parameterized sizes, unsigned inputs.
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

  function automatic logic [OUTPUT_DATA_WIDTH-1:0] dot_product(input logic [$clog2(ROW_A)-1:0] r, input logic [$clog2(COL_B)-1:0] c);
    logic [OUTPUT_DATA_WIDTH-1:0] acc;
    logic [$clog2(ROW_A * COL_A)-1:0] idx_a;
    logic [$clog2(ROW_A * COL_A * INPUT_DATA_WIDTH)-1:0] hi_a;
    logic [$clog2(ROW_A * COL_A * INPUT_DATA_WIDTH)-1:0] lo_a;
    logic [INPUT_DATA_WIDTH-1:0] a_elem;
    logic [$clog2(ROW_B * COL_B)-1:0] idx_b;
    logic [$clog2(ROW_B * COL_B * INPUT_DATA_WIDTH)-1:0] hi_b;
    logic [$clog2(ROW_B * COL_B * INPUT_DATA_WIDTH)-1:0] lo_b;
    logic [INPUT_DATA_WIDTH-1:0] b_elem;
    logic [2 * INPUT_DATA_WIDTH-1:0] prod;
    logic [OUTPUT_DATA_WIDTH-1:0] prod_ext;
    acc = 0;
    for (int k = 0; k <= COL_A - 1; k++) begin
      idx_a = ((COL_A - 1) - k) * ROW_A + ((ROW_A - 1) - r);
      hi_a = (ROW_A * COL_A * INPUT_DATA_WIDTH - 1) - idx_a * INPUT_DATA_WIDTH;
      lo_a = hi_a - (INPUT_DATA_WIDTH - 1);
      a_elem = matrix_a[lo_a +: INPUT_DATA_WIDTH];
      idx_b = ((COL_B - 1) - c) * ROW_B + ((ROW_B - 1) - k);
      hi_b = (ROW_B * COL_B * INPUT_DATA_WIDTH - 1) - idx_b * INPUT_DATA_WIDTH;
      lo_b = hi_b - (INPUT_DATA_WIDTH - 1);
      b_elem = matrix_b[lo_b +: INPUT_DATA_WIDTH];
      prod = a_elem * b_elem;
      prod_ext = OUTPUT_DATA_WIDTH'(prod);
      acc = OUTPUT_DATA_WIDTH'(acc + prod_ext);
    end
    dot_product = acc;
  endfunction
  
  function automatic logic [$clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH)-1:0] hi_index(input logic [$clog2(ROW_A)-1:0] r, input logic [$clog2(COL_B)-1:0] c);
    logic [$clog2(ROW_A * COL_B)-1:0] idx_c;
    logic [$clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH)-1:0] hi;
    idx_c = ((COL_B - 1) - c) * ROW_A + ((ROW_A - 1) - r);
    hi = (ROW_A * COL_B * OUTPUT_DATA_WIDTH - 1) - idx_c * OUTPUT_DATA_WIDTH;
    hi_index = hi;
  endfunction
  
  // Default output width sized to hold sum of COL_A products of INPUT_DATA_WIDTH*INPUT_DATA_WIDTH
  // Helper: compute a single dot-product for row `r` and column `c`.
  // accumulator sized to the declared output width
  // index into flattened matrix_a for element A[r][k]
  // index into flattened matrix_b for element B[k][c]
  // product width = 2 * INPUT_DATA_WIDTH (auto-widen from *); resize to OUTPUT_DATA_WIDTH
  // accumulate with wrapping add on the declared output width (avoids accidental widening)
  // Helper: compute the high-bit index in the flattened output for element (r,c)
  // explicitly type intermediates so generated SV has correct widths (avoids 1-bit default)
  // Combinational construction: compute every output element and write into the flattened output
  always_comb begin
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        // compute dot and place into the flattened output at the position matching the prompt's MSB-first flattening
        // use helper function to compute the hi index so we avoid declaring local `let` bindings inside comb
        matrix_c[hi_index(r, c) - (OUTPUT_DATA_WIDTH - 1) +: OUTPUT_DATA_WIDTH] = dot_product(r, c);
      end
    end
  end

endmodule

