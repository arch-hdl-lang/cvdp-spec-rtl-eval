//! ---
//! spec_md: doc/specs/gf_multiplier.md
//! tags: [gf, finite-field, combinational]
//! ---
//!
//! 4-bit Galois Field multiplier GF(2^4) using irreducible polynomial x^4 + x + 1 (0b10011).
/// 4-bit GF(2^4) multiplier. Computes product = A * B in GF(2^4) with polynomial x^4 + x + 1.
module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  logic [4:0] poly5;
  logic [4:0] mul0;
  logic [3:0] res0;
  logic [3:0] res1;
  logic [5:0] shifted0_full;
  logic [4:0] shifted0;
  logic [4:0] mul1;
  logic [3:0] res2;
  logic [5:0] shifted1_full;
  logic [4:0] shifted1;
  logic [4:0] mul2;
  logic [3:0] res3;
  logic [5:0] shifted2_full;
  logic [4:0] shifted2;
  logic [4:0] mul3;
  logic [3:0] res4;
  //! Uses a shift-and-xor algorithm: for each bit of B (LSB..MSB) conditionally XOR
  //! the current multiplicand into the running result, then shift the multiplicand
  //! left by one and reduce by the irreducible polynomial 5'b10011 whenever the
  //! shifted value has its MSB set.
  // 5-bit representation of the irreducible polynomial x^4 + x + 1 = b10011 (decimal 19)
  assign poly5 = 19;
  // Stage 0: initialize multiplicand (5 bits) and result (4 bits)
  assign mul0 = 5'($unsigned(A));
  assign res0 = 0;
  // Step for B[0]
  assign res1 = B[0] == 1 ? res0 ^ mul0[3:0] : res0;
  assign shifted0_full = 6'($unsigned(mul0)) << 1;
  // widen before shift
  assign shifted0 = shifted0_full[4:0];
  assign mul1 = shifted0[4] == 1 ? shifted0 ^ poly5 : shifted0;
  // Step for B[1]
  assign res2 = B[1] == 1 ? res1 ^ mul1[3:0] : res1;
  assign shifted1_full = 6'($unsigned(mul1)) << 1;
  assign shifted1 = shifted1_full[4:0];
  assign mul2 = shifted1[4] == 1 ? shifted1 ^ poly5 : shifted1;
  // Step for B[2]
  assign res3 = B[2] == 1 ? res2 ^ mul2[3:0] : res2;
  assign shifted2_full = 6'($unsigned(mul2)) << 1;
  assign shifted2 = shifted2_full[4:0];
  assign mul3 = shifted2[4] == 1 ? shifted2 ^ poly5 : shifted2;
  // Step for B[3]
  assign res4 = B[3] == 1 ? res3 ^ mul3[3:0] : res3;
  // Drive the output combinationally
  assign result = res4;

endmodule

