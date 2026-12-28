module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic data_in,
  output logic encoded_bit1,
  output logic encoded_bit2
);

  // Registered 1-cycle outputs: encoded bits follow the sampled input and previous two bits
  // shift-register holding previous two input bits: sr[1] = oldest (n-2), sr[0] = n-1
  logic [1:0] sr;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1 <= 0;
      encoded_bit2 <= 0;
      sr <= 0;
    end else begin
      // Generator polynomials (K=3): g1 = 111 -> bit = d ^ d[n-1] ^ d[n-2]
      //                         g2 = 101 -> bit = d ^ d[n-2]
      encoded_bit1 <= data_in ^ sr[0] ^ sr[1];
      encoded_bit2 <= data_in ^ sr[1];
      // shift in the newest bit; sr becomes {previous_msb, d}
      // sr[0] is the most-recent previous bit (d[n-1]), sr[1] is older (d[n-2])
      sr <= {sr[0], data_in};
    end
  end

endmodule

