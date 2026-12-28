/// Matrix multiplier: combinational, parameterized sizes, unsigned inputs.
module matrix_multiplier #(
  parameter int ROW_A = 4,
  parameter int COL_A = 4,
  parameter int ROW_B = 4,
  parameter int COL_B = 4,
  parameter int INPUT_DATA_WIDTH = 8,
  parameter int OUTPUT_DATA_WIDTH = 2 * INPUT_DATA_WIDTH + $clog2(COL_A),
  localparam int IDX_A_W = ROW_A * COL_A > 1 ? $clog2(ROW_A * COL_A) : 1,
  localparam int IDX_A_BITS_W = ROW_A * COL_A * INPUT_DATA_WIDTH > 1 ? $clog2(ROW_A * COL_A * INPUT_DATA_WIDTH) : 1,
  localparam int IDX_B_W = ROW_B * COL_B > 1 ? $clog2(ROW_B * COL_B) : 1,
  localparam int IDX_B_BITS_W = ROW_B * COL_B * INPUT_DATA_WIDTH > 1 ? $clog2(ROW_B * COL_B * INPUT_DATA_WIDTH) : 1,
  localparam int IDX_C_W = ROW_A * COL_B > 1 ? $clog2(ROW_A * COL_B) : 1,
  localparam int IDX_C_BITS_W = ROW_A * COL_B * OUTPUT_DATA_WIDTH > 1 ? $clog2(ROW_A * COL_B * OUTPUT_DATA_WIDTH) : 1,
  localparam int ROW_IDX_W = ROW_A > 1 ? $clog2(ROW_A) : 1,
  localparam int COL_B_IDX_W = COL_B > 1 ? $clog2(COL_B) : 1
) (
  input logic [ROW_A * COL_A * INPUT_DATA_WIDTH-1:0] matrix_a,
  input logic [ROW_B * COL_B * INPUT_DATA_WIDTH-1:0] matrix_b,
  output logic [ROW_A * COL_B * OUTPUT_DATA_WIDTH-1:0] matrix_c
);

  function automatic logic [OUTPUT_DATA_WIDTH-1:0] dot_product(input logic [ROW_IDX_W-1:0] r, input logic [COL_B_IDX_W-1:0] c);
    logic [OUTPUT_DATA_WIDTH-1:0] acc;
    logic [IDX_A_W-1:0] idx_a;
    logic [IDX_A_BITS_W-1:0] hi_a;
    logic [IDX_A_BITS_W-1:0] lo_a;
    logic [INPUT_DATA_WIDTH-1:0] a_elem;
    logic [IDX_B_W-1:0] idx_b;
    logic [IDX_B_BITS_W-1:0] hi_b;
    logic [IDX_B_BITS_W-1:0] lo_b;
    logic [INPUT_DATA_WIDTH-1:0] b_elem;
    logic [2 * INPUT_DATA_WIDTH-1:0] prod;
    logic [OUTPUT_DATA_WIDTH-1:0] prod_ext;
    acc = 0;
    for (int k = 0; k <= COL_A - 1; k++) begin
      idx_a = IDX_A_W'(IDX_A_W'(r) * COL_A + k);
      hi_a = IDX_A_BITS_W'(ROW_A * COL_A * INPUT_DATA_WIDTH - 1) - IDX_A_BITS_W'(idx_a * INPUT_DATA_WIDTH);
      lo_a = hi_a - IDX_A_BITS_W'(INPUT_DATA_WIDTH - 1);
      a_elem = matrix_a[lo_a +: INPUT_DATA_WIDTH];
      idx_b = IDX_B_W'(k * COL_B + c);
      hi_b = IDX_B_BITS_W'(ROW_B * COL_B * INPUT_DATA_WIDTH - 1) - IDX_B_BITS_W'(idx_b * INPUT_DATA_WIDTH);
      lo_b = hi_b - IDX_B_BITS_W'(INPUT_DATA_WIDTH - 1);
      b_elem = matrix_b[lo_b +: INPUT_DATA_WIDTH];
      prod = a_elem * b_elem;
      prod_ext = OUTPUT_DATA_WIDTH'(prod);
      acc = OUTPUT_DATA_WIDTH'(acc + prod_ext);
    end
    dot_product = acc;
  endfunction
  
  function automatic logic [IDX_C_BITS_W-1:0] hi_index(input logic [ROW_IDX_W-1:0] r, input logic [COL_B_IDX_W-1:0] c);
    logic [IDX_C_W-1:0] idx_c;
    logic [IDX_C_BITS_W-1:0] hi;
    idx_c = IDX_C_W'(IDX_C_W'(r) * COL_B + c);
    hi = IDX_C_BITS_W'(ROW_A * COL_B * OUTPUT_DATA_WIDTH - 1) - IDX_C_BITS_W'(idx_c * OUTPUT_DATA_WIDTH);
    hi_index = hi;
  endfunction
  
  // Default output width sized to hold sum of COL_A products of INPUT_DATA_WIDTH*INPUT_DATA_WIDTH
  // Prevent zero-width cast expressions by forcing minimum widths of 1
  // per-dimension index widths to avoid unused-bit warnings in generated SV
  // Helper: compute a single dot-product for row `r` and column `c`.
  // accumulator sized to the declared output width
  // compute typed indices explicitly; use min-width local params
  // product width = 2 * INPUT_DATA_WIDTH (auto-widen from *); resize to OUTPUT_DATA_WIDTH
  // accumulate with wrapping add on the declared output width (avoids accidental widening)
  // Helper: compute the high-bit index in the flattened output for element (r,c)
  // Combinational construction: compute every output element and write into the flattened output
  always_comb begin
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        // compute start index in matched width to avoid unnecessary width expansion warnings
        matrix_c[hi_index(ROW_IDX_W'(r), COL_B_IDX_W'(c)) - IDX_C_BITS_W'(OUTPUT_DATA_WIDTH - 1) +: OUTPUT_DATA_WIDTH] = dot_product(ROW_IDX_W'(r), COL_B_IDX_W'(c));
      end
    end
  end

endmodule

