// Generate/Propagate (GP) module for a carry-lookahead adder
// Comb logic: generate = A & B; propagate = A | B; Cout = generate | (propagate & Cin)
module GP (
  input logic [0:0] i_A,
  input logic [0:0] i_B,
  input logic [0:0] i_Cin,
  output logic [0:0] o_generate,
  output logic [0:0] o_propagate,
  output logic [0:0] o_Cout
);

  // combinational outputs
  assign o_generate = i_A & i_B;
  assign o_propagate = i_A | i_B;
  assign o_Cout = o_generate | (o_propagate & i_Cin);

endmodule

