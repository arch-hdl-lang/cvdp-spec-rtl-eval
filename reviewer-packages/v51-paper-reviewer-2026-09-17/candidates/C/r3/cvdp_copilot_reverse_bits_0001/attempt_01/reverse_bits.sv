/// reverse_bits: combinational bit-reversal for a 32-bit input.
///
/// Design intent: produce num_out where bit i of num_in appears at bit
/// (31 - i) of num_out. Implemented as a pure combinational module.
module reverse_bits (
  input logic [31:0] num_in,
  output logic [31:0] num_out
);

  always_comb begin
    for (int i = 0; i <= 31; i++) begin
      num_out[31 - i] = num_in[i];
    end
  end

endmodule

