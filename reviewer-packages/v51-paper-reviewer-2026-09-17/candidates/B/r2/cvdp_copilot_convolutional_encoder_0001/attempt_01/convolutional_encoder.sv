// convolutional_encoder.sv
// Convolutional encoder with constraint length K=3
// g1 = 111 (x^2 + x + 1), g2 = 101 (x^2 + 1)

module convolutional_encoder (
  input  logic clk,
  input  logic rst, // asynchronous active-high reset
  input  logic data_in,
  output logic encoded_bit1,
  output logic encoded_bit2
);

  // shift register holds previous two input bits:
  // sr[0] = previous input (one cycle ago)
  // sr[1] = previous input (two cycles ago)
  logic [1:0] sr;

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      sr <= 2'b00;
      encoded_bit1 <= 1'b0;
      encoded_bit2 <= 1'b0;
    end else begin
      // compute encoded bits from current input and previous bits
      encoded_bit1 <= data_in ^ sr[0] ^ sr[1]; // g1 = 111
      encoded_bit2 <= data_in ^ sr[1];         // g2 = 101

      // update shift register: newest bit becomes sr[0]
      sr <= {data_in, sr[0]};
    end
  end

endmodule
