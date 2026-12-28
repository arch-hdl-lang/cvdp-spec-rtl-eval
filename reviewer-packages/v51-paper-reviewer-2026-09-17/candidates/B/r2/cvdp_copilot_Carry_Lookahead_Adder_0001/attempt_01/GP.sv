// GP.sv
// Generate/Propagate module for carry lookahead adder
module GP (
    input  logic i_A,
    input  logic i_B,
    input  logic i_Cin,
    output logic o_generate,
    output logic o_propagate,
    output logic o_Cout
);

    // Generate: both bits set
    assign o_generate  = i_A & i_B;

    // Propagate: either bit set
    assign o_propagate = i_A | i_B;

    // Carry-out: generate or (propagate and carry-in)
    assign o_Cout = o_generate | (o_propagate & i_Cin);

endmodule
