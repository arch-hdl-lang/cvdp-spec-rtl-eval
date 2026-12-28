/// 4-bit GF(2^4) multiplier using irreducible polynomial x^4 + x + 1 (0b10011)
/// Combinational implementation: processes multiplier LSB->MSB, conditionally
/// xors the running result with the multiplicand, then shifts and reduces the
/// multiplicand. Internal 4-bit wires hold the multiplicand and intermediate
/// result values per the specification.
module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  // internal combinational 4-bit storage (acts as the "registers" described)
  logic [3:0] mult;
  logic [3:0] res_w;
  // initialize
  // polynomial low-part for reduction when MSB carry occurs: 10011 -> low4 = 0011
  // shift left by one (keep low 4 bits) and reduce when carry (MSB) was set
  // drive output combinationally
  assign result = res_w;
  always_comb begin
    mult = A;
    res_w = 0;
    for (int i = 0; i <= 3; i++) begin
      if (B[i]) begin
        res_w = res_w ^ mult;
      end
      if (mult[3]) begin
        mult = {mult[2:0], 1'd0} ^ 4'd3;
      end else begin
        mult = {mult[2:0], 1'd0};
      end
    end
  end

endmodule

