//! ---
//! spec_md: doc/specs/reverse_bits.md
//! tags: [bit-reverse, swizzle, combinational]
//! refs:
//!   - "cvdp_copilot_reverse_bits_0001"
//! ---
//!
//! Combinational module that reverses the bit order of a 32-bit input.
/// Reverse the bits of a 32-bit unsigned input.
///
/// Produces num_out where bit i of num_out == bit 31-i of num_in.
module reverse_bits (
  input logic [31:0] num_in,
  output logic [31:0] num_out
);

  //! Simple fixed-width (32) bit-reversal. Purely combinational; no clocks or resets.
  // Build the reversed vector with MSB first: num_in[0] becomes MSB of num_out
  assign num_out = {num_in[0], num_in[1], num_in[2], num_in[3], num_in[4], num_in[5], num_in[6], num_in[7], num_in[8], num_in[9], num_in[10], num_in[11], num_in[12], num_in[13], num_in[14], num_in[15], num_in[16], num_in[17], num_in[18], num_in[19], num_in[20], num_in[21], num_in[22], num_in[23], num_in[24], num_in[25], num_in[26], num_in[27], num_in[28], num_in[29], num_in[30], num_in[31]};

endmodule

