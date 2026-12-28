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
  // Registered encoder outputs: sample input and history on clock edge
  logic encoded_bit1_r;
  logic encoded_bit2_r;
  // Drive output ports from registered signals
  assign encoded_bit1 = encoded_bit1_r;
  assign encoded_bit2 = encoded_bit2_r;
  // Update outputs and shift register on rising clock: all read pre-update state
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1_r <= 0;
      encoded_bit2_r <= 0;
      shift_r <= 0;
    end else begin
      // encoded_bit1 = data_in xor sr[0] xor sr[1]
      encoded_bit1_r <= data_in ^ shift_r[0] ^ shift_r[1];
      // encoded_bit2 = data_in xor sr[1]
      encoded_bit2_r <= data_in ^ shift_r[1];
      // shift register: new state = {data_in, sr[1]} (shift previous history)
      shift_r <= {data_in, shift_r[1]};
    end
  end

endmodule

