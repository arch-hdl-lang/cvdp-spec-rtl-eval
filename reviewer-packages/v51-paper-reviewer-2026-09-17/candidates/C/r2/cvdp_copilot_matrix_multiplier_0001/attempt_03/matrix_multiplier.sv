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
      idx_a = ($clog2(ROW_A * COL_A))'(($clog2(ROW_A * COL_A))'(r) * COL_A + k);
      hi_a = ($clog2(ROW_A * COL_A * INPUT_DATA_WIDTH))'(ROW_A * COL_A * INPUT_DATA_WIDTH - 1) - ($clog2(ROW_A * COL_A * INPUT_DATA_WIDTH))'(idx_a * INPUT_DATA_WIDTH);
      lo_a = hi_a - ($clog2(ROW_A * COL_A * INPUT_DATA_WIDTH))'(INPUT_DATA_WIDTH - 1);
      a_elem = matrix_a[lo_a +: INPUT_DATA_WIDTH];
      idx_b = ($clog2(ROW_B * COL_B))'(k * COL_B + c);
      hi_b = ($clog2(ROW_B * COL_B * INPUT_DATA_WIDTH))'(ROW_B * COL_B * INPUT_DATA_WIDTH - 1) - ($clog2(ROW_B * COL_B * INPUT_DATA_WIDTH))'(idx_b * INPUT_DATA_WIDTH);
      lo_b = hi_b - ($clog2(ROW_B * COL_B * INPUT_DATA_WIDTH))'(INPUT_DATA_WIDTH - 1);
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
    idx_c = ($clog2(ROW_A * COL_B))'(($clog2(ROW_A * COL_B))'(r) * COL_B + c);
    hi = ($clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH))'(ROW_A * COL_B * OUTPUT_DATA_WIDTH - 1) - ($clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH))'(idx_c * OUTPUT_DATA_WIDTH);
    hi_index = hi;
  endfunction
  
  // Default output width sized to hold sum of COL_A products of INPUT_DATA_WIDTH*INPUT_DATA_WIDTH
  // Helper: compute a single dot-product for row `r` and column `c`.
  // Use 32-bit typed function arguments to match untyped loop iterators and
  // avoid width-truncation warnings from downstream tools. Internals below
  // use explicitly sized temporaries where needed.
  // accumulator sized to the declared output width
  // The flattened representation in the spec places a11 at the LSB and
  // a{ROW_A}{COL_A} at the MSB. That corresponds to row-major ordering
  // with idx = r*COL_A + k. Compute typed indices explicitly to avoid
  // unintended 1-bit temporaries in generated SV.
  // compute small-width index from the 32-bit loop iterator, then
  // perform width-safe arithmetic with explicit resizes to avoid
  // tool width/unused-bit warnings.
  // compute index with exact width to avoid unused-bit warnings
  // For matrix_b the flattening also places b11 at LSB; index by row-major
  // as idx = k*COL_B + c (k is the row in B when multiplying)
  // product width = 2 * INPUT_DATA_WIDTH (auto-widen from *); resize to OUTPUT_DATA_WIDTH
  // accumulate with wrapping add on the declared output width (avoids accidental widening)
  // Helper: compute the high-bit index in the flattened output for element (r,c)
  // Use row-major ordering consistent with the spec: idx = r*COL_B + c
  // Combinational construction: compute every output element and write into the flattened output
  always_comb begin
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        // assign each output bit explicitly to avoid generated +: slice forms
        for (int b = 0; b <= OUTPUT_DATA_WIDTH - 1; b++) begin
          matrix_c[hi_index($clog2(ROW_A)'(r), $clog2(COL_B)'(c)) - ($clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH))'(b)] = dot_product($clog2(ROW_A)'(r), $clog2(COL_B)'(c))[(OUTPUT_DATA_WIDTH - 1) - b];
        end
      end
    end
  end

endmodule

