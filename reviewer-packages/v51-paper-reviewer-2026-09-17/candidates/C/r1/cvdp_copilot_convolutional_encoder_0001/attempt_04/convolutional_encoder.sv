/// Convolutional encoder (constraint length K=3)
/// g1 = 111 (x^2 + x + 1) -> encoded_bit1
/// g2 = 101 (x^2 + 1)       -> encoded_bit2
module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic data_in,
  output logic encoded_bit1,
  output logic encoded_bit2
);

  // Single clock domain, asynchronous active-high reset
  // serial input bit
  // g1 output (111)
  // g2 output (101)
  // Shift-register holds previous 2 bits: {sr[1], sr[0]}
  logic [1:0] shift_r;
  // Combinational encoder outputs: compute from current input and history
  assign encoded_bit1 = data_in ^ shift_r[0] ^ shift_r[1];
  assign encoded_bit2 = data_in ^ shift_r[1];
  // encoded_bit1 = data_in xor sr[0] xor sr[1]
  // encoded_bit2 = data_in xor sr[1]
  // Update shift register on rising clock: store latest input and retain history
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      shift_r <= 0;
    end else begin
      // shift register: new state = {data_in, sr[1]} (most recent at msb)
      shift_r <= {data_in, shift_r[1]};
    end
  end

endmodule

