//! ---
//! spec_md: doc/specs/gp.md
//! tags: [cla, adder, gp]
//! ---
//!
//! Generate/Propagate (GP) cell for a carry-lookahead adder.
/// Single-bit GP cell: computes generate, propagate, and carry-out for one bit.
module GP (
  input logic i_A,
  input logic i_B,
  input logic i_Cin,
  output logic o_generate,
  output logic o_propagate,
  output logic o_Cout
);

  //! Combinational GP logic used by carry-lookahead structures.
  // Combinational assignments follow the truth table in the spec.
  assign o_generate = i_A && i_B;
  assign o_propagate = i_A || i_B;
  assign o_Cout = o_generate || o_propagate && i_Cin;

endmodule

