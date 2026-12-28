//! ---
//! spec_md: doc/specs/gp.md
//! tags: [carry-lookahead, gp, adder]
//! ---
//!
//! Generate/Propagate (GP) cell for a carry-lookahead adder. Computes the
//! per-bit generate and propagate signals and the resulting carry-out.
/// Single-bit Generate/Propagate (GP) cell.
module GP (
  input logic i_A,
  input logic i_B,
  input logic i_Cin,
  output logic o_generate,
  output logic o_propagate,
  output logic o_Cout
);

  //! Simple combinational GP cell for a carry-lookahead adder.
  // Combinational definitions follow the truth table in the spec.
  assign o_generate = i_A && i_B;
  assign o_propagate = i_A || i_B;
  assign o_Cout = o_generate || o_propagate && i_Cin;

endmodule

