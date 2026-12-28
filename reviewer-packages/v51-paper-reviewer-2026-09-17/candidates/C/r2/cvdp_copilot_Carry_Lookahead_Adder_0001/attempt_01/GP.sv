// Generate/Propagate (GP) module for a carry-lookahead adder
// - o_generate: high when i_A and i_B both 1 (generate)
// - o_propagate: high when i_A or i_B is 1 (propagate)
// - o_Cout: carry-out = generate || (propagate && i_Cin)
module GP (
  input logic i_A,
  input logic i_B,
  input logic i_Cin,
  output logic o_generate,
  output logic o_propagate,
  output logic o_Cout
);

  assign o_generate = i_A & i_B;
  assign o_propagate = i_A | i_B;
  assign o_Cout = o_generate | (o_propagate & i_Cin);

endmodule

// basic bitwise/boolean combinational logic
