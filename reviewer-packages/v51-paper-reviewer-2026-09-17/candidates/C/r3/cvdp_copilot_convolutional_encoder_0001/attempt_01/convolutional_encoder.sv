// Convolutional encoder, constraint length K=3, generators g1=111, g2=101
// Encodes one serial input bit per clock into two output bits.
module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic data_in,
  output logic encoded_bit1,
  output logic encoded_bit2
);

  logic eb1;
  logic eb2;
  // 2-bit shift register holding previous two input bits:
  // sr[0] = bit at t-1 (most recent previous), sr[1] = bit at t-2 (older)
  logic [1:0] sr;
  // Compute outputs from current input and previous bits using generator polynomials:
  // g1 = 111 -> encoded_bit1 = data_in ^ sr[0] ^ sr[1]
  // g2 = 101 -> encoded_bit2 = data_in ^ sr[1]
  // combinational encoded-bit expressions derived from current input and
  // the pre-update shift-register state. These are visible to the seq
  // block and assigned into registered outputs with one-cycle latency.
  assign eb1 = data_in ^ sr[0] ^ sr[1];
  // g1 = 111
  assign eb2 = data_in ^ sr[1];
  // g2 = 101
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1 <= 0;
      encoded_bit2 <= 0;
      sr <= 0;
    end else begin
      // register outputs with 1-cycle latency (q@1 <= expr)
      encoded_bit1 <= eb1;
      encoded_bit2 <= eb2;
      // update shift register: shift in current data_in
      sr <= {sr[0], data_in};
    end
  end

endmodule

