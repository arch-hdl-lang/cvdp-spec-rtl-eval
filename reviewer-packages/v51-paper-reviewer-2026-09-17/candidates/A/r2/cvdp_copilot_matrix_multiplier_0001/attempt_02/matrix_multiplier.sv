//! ---
//! spec_md: doc/specs/matrix_multiplier.md
//! tags: [matrix, multiplier, combinational]
//! ---
//!
//! Parameterized combinational matrix multiplier. Accepts flattened input matrices
//! (row-major, LSB holds element [0,0]) and produces flattened output matrix
//! (row-major, same flatten ordering). Supports unsigned inputs and parameterized
//! dimensions; output width should be provided by the evaluator.
/// Parameterized combinational matrix multiplier.
module matrix_multiplier #(
  parameter int ROW_A = 4,
  parameter int COL_A = 4,
  parameter int ROW_B = 4,
  parameter int COL_B = 4,
  parameter int INPUT_DATA_WIDTH = 8,
  parameter int OUTPUT_DATA_WIDTH = 18,
  localparam int A_FLAT_W = ROW_A * COL_A * INPUT_DATA_WIDTH,
  localparam int B_FLAT_W = ROW_B * COL_B * INPUT_DATA_WIDTH,
  localparam int OUT_FLAT_W = ROW_A * COL_B * OUTPUT_DATA_WIDTH,
  localparam int PROD_W = INPUT_DATA_WIDTH * 2,
  localparam int IDX_A_W = A_FLAT_W <= 1 ? 1 : $clog2(A_FLAT_W),
  localparam int IDX_B_W = B_FLAT_W <= 1 ? 1 : $clog2(B_FLAT_W)
) (
  input logic [A_FLAT_W-1:0] matrix_a,
  input logic [B_FLAT_W-1:0] matrix_b,
  output logic [OUT_FLAT_W-1:0] matrix_c
);

  function automatic logic [OUTPUT_DATA_WIDTH-1:0] compute_cell(input logic [31:0] r, input logic [31:0] c);
    logic [OUTPUT_DATA_WIDTH-1:0] acc;
    logic [IDX_A_W-1:0] a_idx;
    logic [INPUT_DATA_WIDTH-1:0] a_val;
    logic [IDX_B_W-1:0] b_idx;
    logic [INPUT_DATA_WIDTH-1:0] b_val;
    logic [PROD_W-1:0] prod;
    logic [OUTPUT_DATA_WIDTH-1:0] prod_ext;
    acc = 0;
    for (int k = 0; k <= COL_A - 1; k++) begin
      a_idx = IDX_A_W'((r * COL_A + k) * INPUT_DATA_WIDTH);
      a_val = matrix_a[a_idx +: INPUT_DATA_WIDTH];
      b_idx = IDX_B_W'((k * COL_B + c) * INPUT_DATA_WIDTH);
      b_val = matrix_b[b_idx +: INPUT_DATA_WIDTH];
      prod = $unsigned(a_val) * $unsigned(b_val);
      prod_ext = OUTPUT_DATA_WIDTH'($unsigned(prod));
      acc = OUTPUT_DATA_WIDTH'(acc + prod_ext);
    end
    compute_cell = acc;
  endfunction
  
  // parameters
  // should equal COL_A in use
  // default; evaluator will set to 2*INPUT + ceil(log2(COL_A))
  // local computed widths
  // ports: flattened vectors, row-major, element (r,c) at index ((r*COL)+c)
  // helper function: compute single output cell (r,c)
  // flattened output temporary (module-scope wire)
  logic [OUT_FLAT_W-1:0] out_flat;
  // comb: compute every output element and pack into out_flat
  always_comb begin
    for (int r = 0; r <= ROW_A - 1; r++) begin
      for (int c = 0; c <= COL_B - 1; c++) begin
        out_flat[(r * COL_B + c) * OUTPUT_DATA_WIDTH +: OUTPUT_DATA_WIDTH] = compute_cell(r, c);
      end
    end
    matrix_c = out_flat;
  end

endmodule

