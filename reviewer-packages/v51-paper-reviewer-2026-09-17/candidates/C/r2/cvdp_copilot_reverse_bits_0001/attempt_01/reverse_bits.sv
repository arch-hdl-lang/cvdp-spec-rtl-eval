module reverse_bits (
  input logic [31:0] num_in,
  output logic [31:0] num_out
);

  // Reverse the bits of a 32-bit input combinationally.
  always_comb begin
    // For each bit position i in the input, drive the output bit at 31-i.
    for (int i = 0; i <= 31; i++) begin
      num_out[31 - i] = num_in[i];
    end
  end

endmodule

