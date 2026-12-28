//! ---
//! spec_md: doc/specs/gf_multiplier.md
//! tags: [gf, finite-field, combinational]
//! ---
//!
//! 4-bit GF(2^4) multiplier using irreducible polynomial x^4 + x + 1 (0b10011).
//! Combinational, produces result whenever inputs change.
/// 4-bit GF(2^4) multiplier using irreducible polynomial x^4 + x + 1.
///
/// Computes result = A * B in GF(2^4) with polynomial reduction; combinational.
module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  logic [3:0] m0;
  logic [3:0] r0;
  logic [3:0] mask0;
  logic [3:0] r1;
  logic [4:0] m0_5;
  logic [4:0] m0_5_mask;
  logic [4:0] m0_5_red;
  logic [3:0] m1;
  logic [3:0] mask1;
  logic [3:0] r2;
  logic [4:0] m1_5;
  logic [4:0] m1_5_mask;
  logic [4:0] m1_5_red;
  logic [3:0] m2;
  logic [3:0] mask2;
  logic [3:0] r3;
  logic [4:0] m2_5;
  logic [4:0] m2_5_mask;
  logic [4:0] m2_5_red;
  logic [3:0] m3;
  logic [3:0] mask3;
  logic [3:0] r4;
  // initial multiplicand and running result
  assign m0 = A;
  assign r0 = 0;
  // iteration 0 (LSB)
  assign mask0 = {4{$unsigned(B[0])}};
  assign r1 = r0 ^ (m0 & mask0);
  assign m0_5 = {m0, 1'd0};
  assign m0_5_mask = {5{$unsigned(m0_5[4])}};
  assign m0_5_red = m0_5 ^ ('b10011 & m0_5_mask);
  assign m1 = m0_5_red[3:0];
  // iteration 1
  assign mask1 = {4{$unsigned(B[1])}};
  assign r2 = r1 ^ (m1 & mask1);
  assign m1_5 = {m1, 1'd0};
  assign m1_5_mask = {5{$unsigned(m1_5[4])}};
  assign m1_5_red = m1_5 ^ ('b10011 & m1_5_mask);
  assign m2 = m1_5_red[3:0];
  // iteration 2
  assign mask2 = {4{$unsigned(B[2])}};
  assign r3 = r2 ^ (m2 & mask2);
  assign m2_5 = {m2, 1'd0};
  assign m2_5_mask = {5{$unsigned(m2_5[4])}};
  assign m2_5_red = m2_5 ^ ('b10011 & m2_5_mask);
  assign m3 = m2_5_red[3:0];
  // iteration 3 (MSB)
  assign mask3 = {4{$unsigned(B[3])}};
  assign r4 = r3 ^ (m3 & mask3);
  // final result
  assign result = r4;

endmodule

