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
  // shift_r bit 0 holds the most-recent previous input, bit 1 the older one.
  // After a clock, we want shift_r[0] = data_in and shift_r[1] = previous shift_r[0].
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      shift_r <= 0;
    end else begin
      // new state = {shift_r[0], data_in}  (msb: older, lsb: most-recent)
      shift_r <= {shift_r[0], data_in};
    end
  end

endmodule

