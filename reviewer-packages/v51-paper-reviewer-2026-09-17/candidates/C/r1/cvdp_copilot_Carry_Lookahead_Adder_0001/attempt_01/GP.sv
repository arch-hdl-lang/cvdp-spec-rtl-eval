// Generate/Propagate (GP) module for a carry-lookahead adder
// Computes per-bit generate, propagate, and carry-out signals.
module GP (
  input logic i_A,
  input logic i_B,
  input logic i_Cin,
  output logic o_generate,
  output logic o_propagate,
  output logic o_Cout
);

  // 1-bit operand inputs and carry-in
  // Outputs: generate, propagate, and carry-out
  assign o_generate = i_A & i_B;
  assign o_propagate = i_A | i_B;
  assign o_Cout = o_generate || o_propagate && i_Cin;

endmodule

// generate = A & B
// propagate = A | B
// carry-out = generate OR (propagate AND carry-in)
