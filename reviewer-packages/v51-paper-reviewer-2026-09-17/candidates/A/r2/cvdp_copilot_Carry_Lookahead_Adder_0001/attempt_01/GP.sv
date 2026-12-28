//! ---
//! tags: [arith, cla, generate, propagate]
//! ---
//!
//! Generate/Propagate (GP) cell for a carry-lookahead adder: computes
//! per-bit generate, propagate, and carry-out signals from single-bit
//! inputs.
/// Single-bit Generate/Propagate (GP) cell.
///
/// Computes:
///   o_generate = i_A & i_B
///   o_propagate = i_A | i_B
///   o_Cout = o_generate | (o_propagate & i_Cin)
module GP (
  input logic i_A,
  input logic i_B,
  input logic i_Cin,
  output logic o_generate,
  output logic o_propagate,
  output logic o_Cout
);

  //! Combinational implementation: drive outputs directly with let assignments.
  assign o_generate = i_A && i_B;
  assign o_propagate = i_A || i_B;
  assign o_Cout = o_generate || o_propagate && i_Cin;

endmodule

