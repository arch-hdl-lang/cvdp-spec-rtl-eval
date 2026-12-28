module GP (
    input  wire i_A,
    input  wire i_B,
    input  wire i_Cin,
    output wire o_generate,
    output wire o_propagate,
    output wire o_Cout
);

assign o_generate  = i_A & i_B;                    // generate when both bits are 1
assign o_propagate = i_A | i_B;                    // propagate when either bit is 1
assign o_Cout      = o_generate | (o_propagate & i_Cin); // carry-out

endmodule
