// reverse_bits.arch
// Combinational bit-reversal module: takes 32-bit input num_in and
// produces 32-bit output num_out with bits reversed (LSB→MSB).
module reverse_bits (
  input logic [31:0] num_in,
  output logic [31:0] num_out
);

  // Combinational mapping: for each output bit i, assign from input bit 31-i
  always_comb begin
    for (int i = 0; i <= 31; i++) begin
      num_out[i] = num_in[31 - i];
    end
  end

endmodule

