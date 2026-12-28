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

  logic a_sign;
  logic b_sign;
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
  // Extract sign bits (MSB)
  assign a_sign = i_A[WIDTH - 1];
  assign b_sign = i_B[WIDTH - 1];
  // Unsigned comparisons (magnitude interpretation)
  assign a_gt_b_unsigned = i_A > i_B;
  assign a_lt_b_unsigned = i_A < i_B;
  // Equality is identical bitwise for signed/unsigned two's-complement
  assign a_eq_b = i_A == i_B;
  // Signed comparison implemented with sign-bit logic to avoid runtime casts.
  // If signs differ: positive > negative. If same sign: for positives use
  // unsigned ordering; for negatives the ordering is reversed.
  assign a_gt_b_signed = a_sign == 0 && b_sign == 1 || a_sign == b_sign && a_sign == 0 && a_gt_b_unsigned || a_sign == b_sign && a_sign == 1 && a_lt_b_unsigned;
  assign a_lt_b_signed = a_sign == 1 && b_sign == 0 || a_sign == b_sign && a_sign == 0 && a_lt_b_unsigned || a_sign == b_sign && a_sign == 1 && a_gt_b_unsigned;
  // Mode selection (combinational nets)
  assign a_gt_b_mode = i_mode ? a_gt_b_signed : a_gt_b_unsigned;
  assign a_lt_b_mode = i_mode ? a_lt_b_signed : a_lt_b_unsigned;
  assign a_eq_b_mode = a_eq_b;
  // Apply enable: when disabled, outputs are all low
  assign o_greater = i_enable && a_gt_b_mode;
  assign o_less = i_enable && a_lt_b_mode;
  assign o_equal = i_enable && a_eq_b_mode;

endmodule

