//! ---
//! spec_md: doc/specs/signed_unsigned_comparator.md
//! tags: [comparator, signed, magnitude]
//! ---
//!
//! Simple parameterized comparator with signed (two's complement) and
//! magnitude (unsigned) modes. Purely combinational; outputs are
//! active-high when i_enable is asserted.
/// Signed/unsigned (magnitude) comparator.
///
/// Compares two WIDTH-bit inputs either as two's-complement signed
/// integers (i_mode == 1) or as unsigned magnitudes (i_mode == 0).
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

  logic signed_gt;
  logic signed_lt;
  logic unsigned_gt;
  logic unsigned_lt;
  logic eq;
  logic result_greater;
  logic result_less;
  // Ports
  // input A
  // input B
  // active-high enable
  // 1 -> signed mode, 0 -> magnitude (unsigned) mode
  // A > B
  // A < B
  // A == B
  //! Mode/implementation notes:
  //! - signed mode uses two's-complement interpretation via `signed(...)`.
  //! - magnitude mode compares as unsigned values.
  // Intermediate comparators:
  assign signed_gt = $signed(i_A) > $signed(i_B);
  assign signed_lt = $signed(i_A) < $signed(i_B);
  assign unsigned_gt = i_A > i_B;
  assign unsigned_lt = i_A < i_B;
  // equality is bitwise-equality for both modes (two's-complement equal <=> bits equal)
  assign eq = i_A == i_B;
  // select based on mode
  assign result_greater = i_mode && signed_gt || !i_mode && unsigned_gt;
  assign result_less = i_mode && signed_lt || !i_mode && unsigned_lt;
  // drive outputs combinationally; when disabled, all outputs low
  assign o_greater = i_enable && result_greater;
  assign o_less = i_enable && result_less;
  assign o_equal = i_enable && eq;

endmodule

