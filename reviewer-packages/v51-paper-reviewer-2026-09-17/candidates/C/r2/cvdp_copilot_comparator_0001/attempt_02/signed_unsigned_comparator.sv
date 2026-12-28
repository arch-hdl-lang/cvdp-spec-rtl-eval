// signed_unsigned_comparator.arch
// Parameterized comparator supporting signed (two's-complement) and
// magnitude (unsigned) interpretation. Purely combinational; outputs
// are held low when i_enable is low.
module signed_unsigned_comparator #(
  parameter int WIDTH = 5
) (
  input logic [WIDTH-1:0] i_A,
  input logic [WIDTH-1:0] i_B,
  input logic i_enable,
  input logic i_mode,
  output logic o_greater,
  output logic o_less,
  output logic o_equal
);

  logic a_gt_b_unsigned;
  logic a_lt_b_unsigned;
  logic a_eq_b;
  logic a_gt_b_signed;
  logic a_lt_b_signed;
  logic a_gt_b_mode;
  logic a_lt_b_mode;
  logic a_eq_b_mode;
  // Ports
  // i_mode: 1 => signed mode (two's-complement), 0 => magnitude/unsigned mode
  // (Signed comparisons use `signed(...)` reinterpretation; explicit sign
  // bit extracts are unnecessary and removed to avoid unused-signal warnings.)
  // Unsigned comparisons (magnitude interpretation)
  assign a_gt_b_unsigned = i_A > i_B;
  assign a_lt_b_unsigned = i_A < i_B;
  // Equality is identical bitwise for signed/unsigned two's-complement
  assign a_eq_b = i_A == i_B;
  // Signed comparison: reinterpret operands as signed two's-complement and
  // use the language's signed comparison helper. This is simpler and
  // correctly handles edge cases (max positive / max negative) unlike a
  // handcrafted unsigned-magnitude inversion.
  assign a_gt_b_signed = $signed(i_A) > $signed(i_B);
  assign a_lt_b_signed = $signed(i_A) < $signed(i_B);
  // Mode selection (combinational nets)
  assign a_gt_b_mode = i_mode ? a_gt_b_signed : a_gt_b_unsigned;
  assign a_lt_b_mode = i_mode ? a_lt_b_signed : a_lt_b_unsigned;
  assign a_eq_b_mode = a_eq_b;
  // Apply enable: when disabled, outputs are all low
  assign o_greater = i_enable && a_gt_b_mode;
  assign o_less = i_enable && a_lt_b_mode;
  assign o_equal = i_enable && a_eq_b_mode;

endmodule

