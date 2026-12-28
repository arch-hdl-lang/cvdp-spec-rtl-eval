//! ---
//! spec_md: doc/specs/convolutional_encoder.md
//! tags: [convolutional, encoder, k3]
//! ---
//!
//! Convolutional encoder with constraint length K=3 using generators g1=111 and g2=101.
/// Serial-input convolutional encoder (K=3). Produces two encoded bits per input bit.
module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic [0:0] data_in,
  output logic [0:0] encoded_bit1,
  output logic [0:0] encoded_bit2
);

  logic [0:0] cur;
  logic [0:0] sr0;
  logic [0:0] sr1;
  logic [0:0] enc1;
  logic [0:0] enc2;
  //! Implements a rate-1/2 convolutional encoder. g1(x)=x^2 + x + 1 (111), g2(x)=x^2 + 1 (101).
  /// Shift register holding the previous two input bits.
  logic [1:0] shift_r;
  // Combinational helpers: sample current and previous bits for encoding
  assign cur = data_in;
  assign sr0 = shift_r[0];
  assign sr1 = shift_r[1];
  assign enc1 = cur ^ sr0 ^ sr1;
  assign enc2 = cur ^ sr1;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1 <= 0;
      encoded_bit2 <= 0;
      shift_r <= 0;
    end else begin
      encoded_bit1 <= enc1;
      encoded_bit2 <= enc2;
      // Update shift register: oldest <= previous, newest <= current
      shift_r <= {shift_r[0], cur};
    end
  end

endmodule

