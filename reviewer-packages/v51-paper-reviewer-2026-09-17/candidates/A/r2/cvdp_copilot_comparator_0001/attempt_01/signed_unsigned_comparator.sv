//! ---
//! spec_md: doc/specs/signed_unsigned_comparator.md
//! tags: [comparator, signed, magnitude, combinational]
//! refs:
//!   - "cvdp_copilot_comparator_0001"
//! ---
//!
//! Combinational comparator that compares two WIDTH-bit inputs either as
//! two's-complement signed integers (i_mode == 1) or as unsigned magnitudes
//! (i_mode == 0). When i_enable is low, all outputs are inactive (low).
/// Signed/unsigned (magnitude) comparator.
///
/// Compares two WIDTH-bit inputs as signed when i_mode==1, otherwise as
/// unsigned magnitudes. Purely combinational; outputs follow inputs when
/// enabled.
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

  logic eq;
  logic gt;
  logic lt;
  // Ports
  // 1 => signed mode; 0 => magnitude (unsigned) mode
  //! Implementation notes: interpret inputs using signed() in signed mode
  //! and unsigned() in magnitude mode. Equality is bitwise and independent
  //! of interpretation.
  // Equality (same bit pattern) - valid in both modes
  assign eq = i_A == i_B;
  // Mode-dependent comparisons: use signed() when i_mode else unsigned().
  assign gt = i_mode ? $signed(i_A) > $signed(i_B) : $unsigned(i_A) > $unsigned(i_B);
  assign lt = i_mode ? $signed(i_A) < $signed(i_B) : $unsigned(i_A) < $unsigned(i_B);
  // Drive outputs only when enabled
  assign o_greater = i_enable && gt;
  assign o_less = i_enable && lt;
  assign o_equal = i_enable && eq;

endmodule

