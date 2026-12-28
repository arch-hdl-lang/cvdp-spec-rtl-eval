// reverse_bits.sv
// Combinational bit-reversal of a 32-bit input.
module reverse_bits (
  input  logic [31:0] num_in,
  output logic [31:0] num_out
);

  // Reverse bits: num_out[31-i] = num_in[i]
  int i;
  always_comb begin
    for (i = 0; i < 32; i = i + 1) begin
      num_out[31 - i] = num_in[i];
    end
  end

endmodule
