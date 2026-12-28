//! ---
//! spec_md: doc/specs/gf_multiplier.md
//! tags: [gf, gf2m, multiplier]
//! ---
//!
//! 4-bit Galois-field multiplier for GF(2^4) using irreducible polynomial x^4 + x + 1 (0b10011).
/// 4-bit GF(2^4) multiplier using polynomial x^4 + x + 1.
module gf_multiplier (
  input logic [3:0] A,
  input logic [3:0] B,
  output logic [3:0] result
);

  function automatic logic [3:0] xtime(input logic [3:0] a);
    logic [4:0] a5;
    logic [4:0] shifted;
    logic [4:0] poly5;
    logic [4:0] reduced;
    a5 = 5'($unsigned(a));
    shifted = a5 << 1;
    poly5 = 'b10011;
    reduced = shifted ^ poly5;
    if (shifted[4] == 1) begin
      return reduced[3:0];
    end
    return shifted[3:0];
  endfunction
  
  function automatic logic [3:0] gf_mul(input logic [3:0] a, input logic [3:0] b);
    logic [3:0] m0;
    logic [3:0] m1;
    logic [3:0] m2;
    logic [3:0] m3;
    logic [3:0] t0;
    logic [3:0] t1;
    logic [3:0] t2;
    logic [3:0] t3;
    m0 = a;
    m1 = xtime(m0);
    m2 = xtime(m1);
    m3 = xtime(m2);
    t0 = 0;
    if (b[0] == 1) begin
      t0 = m0;
    end
    t1 = 0;
    if (b[1] == 1) begin
      t1 = m1;
    end
    t2 = 0;
    if (b[2] == 1) begin
      t2 = m2;
    end
    t3 = 0;
    if (b[3] == 1) begin
      t3 = m3;
    end
    gf_mul = t0 ^ t1 ^ t2 ^ t3;
  endfunction
  
  /// Multiply-by-x (xtime) in GF(2^4) with poly x^4 + x + 1 (0b10011).
  // widen before shift to capture overflow bit
  // polynomial as 5-bit constant for conditional reduction
  // if overflow (bit 4 set) use reduced low 4 bits, else use shifted low 4 bits
  /// GF(2^4) multiply (combinational): precompute successive xtime powers and
  /// xor selected terms according to B's bits.
  // conditional selection of terms: include mi when corresponding b bit is 1
  // Drive combinational output directly from the pure function
  assign result = gf_mul(A, B);

endmodule

