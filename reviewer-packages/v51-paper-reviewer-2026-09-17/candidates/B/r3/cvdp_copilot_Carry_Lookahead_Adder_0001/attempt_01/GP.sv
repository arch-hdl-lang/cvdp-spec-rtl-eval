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

// Combinational logic: generate = A & B, propagate = A | B
always_comb begin
    o_generate  = i_A & i_B;
    o_propagate = i_A | i_B;
    o_Cout      = o_generate | (o_propagate & i_Cin);
end

endmodule
