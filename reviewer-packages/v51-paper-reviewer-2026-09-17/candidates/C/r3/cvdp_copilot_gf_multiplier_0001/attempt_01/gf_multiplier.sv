module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  // 4-bit GF(2^4) multiplier using irreducible polynomial x^4 + x + 1 (5'b10011)
  // internal 4-bit wires (hold multiplicand and intermediate result combinationally)
  // temporaries for an unrolled, acyclic combinational implementation
  logic [3:0] temp0;
  logic [3:0] temp1;
  logic [3:0] temp2;
  logic [3:0] temp3;
  logic [4:0] shifted0;
  logic [4:0] shifted1;
  logic [4:0] shifted2;
  logic [3:0] res0;
  logic [3:0] res1;
  logic [3:0] res2;
  logic [3:0] res3;
  assign temp0 = A;
  assign res0 = B[0] ? temp0 : 0;
  assign shifted0 = {temp0, 1'd0};
  assign temp1 = shifted0[4] ? shifted0[3:0] ^ 4'd3 : shifted0[3:0];
  assign res1 = B[1] ? temp1 : 0;
  assign shifted1 = {temp1, 1'd0};
  assign temp2 = shifted1[4] ? shifted1[3:0] ^ 4'd3 : shifted1[3:0];
  assign res2 = B[2] ? temp2 : 0;
  assign shifted2 = {temp2, 1'd0};
  assign temp3 = shifted2[4] ? shifted2[3:0] ^ 4'd3 : shifted2[3:0];
  assign res3 = B[3] ? temp3 : 0;
  assign result = res0 ^ res1 ^ res2 ^ res3;

endmodule

// initial multiplicand
// iteration 0 (LSB)
// reduction uses the lower 4 bits XOR with polynomial low bits (4'b0011)
// iteration 1
// iteration 2
// iteration 3 (MSB)
// final XOR reduction
