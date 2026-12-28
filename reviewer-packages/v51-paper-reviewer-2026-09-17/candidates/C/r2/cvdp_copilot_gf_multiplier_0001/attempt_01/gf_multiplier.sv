module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  // 4-bit Galois Field multiplier GF(2^4) using irreducible polynomial x^4 + x + 1 (5'b10011)
  // combinational implementation following the shift-xor algorithm
  logic [4:0] mul_w;
  // 5-bit working multiplicand (to observe overflow before reduction)
  logic [3:0] acc_w;
  // 4-bit accumulated result
  always_comb begin
    // initialize working values
    mul_w = 5'($unsigned(A));
    acc_w = 0;
    for (int i = 0; i <= 3; i++) begin
      // if current multiplier bit is set, xor low 4 bits of multiplicand into accumulator
      if (B[i]) begin
        acc_w = acc_w ^ mul_w[3:0];
      end
      // shift multiplicand left by 1 (keeps 5-bit width so MSB indicates overflow)
      mul_w = mul_w << 1;
      // if overflowed (bit 4 set), reduce by irreducible polynomial 5'b10011
      if (mul_w[4]) begin
        mul_w = mul_w ^ 5'd19;
      end
    end
    // output the final 4-bit result
    result = acc_w;
  end

endmodule

