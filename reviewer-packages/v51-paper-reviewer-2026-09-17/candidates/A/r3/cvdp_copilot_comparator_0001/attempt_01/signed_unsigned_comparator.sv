//! ---
//! spec_md: doc/specs/signed_unsigned_comparator.md
//! tags: [comparator, signed, magnitude, parametric]
//! ---
//!
//! Combinational comparator parameterized by WIDTH. Compares two WIDTH-bit
//! inputs either as two's-complement signed integers (i_mode == 1) or as
//! unsigned magnitudes (i_mode == 0). Outputs are gated by i_enable.
/// Signed/unsigned (magnitude) comparator.
///
/// Produces o_greater/o_less/o_equal when enabled; interprets inputs as
/// two's-complement signed values in signed mode, or as unsigned magnitudes
/// in magnitude mode.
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

  logic signed [WIDTH-1:0] a_s;
  logic signed [WIDTH-1:0] b_s;
  logic [WIDTH-1:0] a_u;
  logic [WIDTH-1:0] b_u;
  logic eq_b;
  logic gt_b;
  logic lt_b;
  // 1 = signed mode, 0 = magnitude (unsigned) mode
  //! Mode notes: signed mode treats MSB as two's-complement sign; magnitude
  //! mode treats both inputs as unsigned magnitudes (ignores sign semantics).
  // Typed intermediates: cast once and use for comparisons to keep intent clear
  assign a_s = $signed(i_A);
  assign b_s = $signed(i_B);
  assign a_u = $unsigned(i_A);
  assign b_u = $unsigned(i_B);
  // Compute boolean results depending on mode and enable. When disabled, all
  // outputs are false.
  assign eq_b = i_enable ? i_mode ? a_s == b_s : a_u == b_u : 1'b0;
  assign gt_b = i_enable ? i_mode ? a_s > b_s : a_u > b_u : 1'b0;
  assign lt_b = i_enable ? i_mode ? a_s < b_s : a_u < b_u : 1'b0;
  // Drive outputs (combinational)
  assign o_greater = gt_b;
  assign o_less = lt_b;
  assign o_equal = eq_b;

endmodule

