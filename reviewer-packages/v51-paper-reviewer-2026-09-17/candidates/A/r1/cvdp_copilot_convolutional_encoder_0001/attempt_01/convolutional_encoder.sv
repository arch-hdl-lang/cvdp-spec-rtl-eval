//! ---
//! spec_md: doc/specs/convolutional_encoder.md
//! tags: [convolutional, convolutional-encoder, viterbi-input]
//! refs: []
//! ---
//!
//! 3-bit constraint convolutional encoder (rate 1/2, K=3) using generators g1=111 and g2=101.
/// Convolutional encoder (K=3) producing two encoded bits per input bit.
module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic [0:0] data_in,
  output logic [0:0] encoded_bit1,
  output logic [0:0] encoded_bit2
);

  logic [0:0] s_in;
  logic [0:0] tap_m1;
  logic [0:0] tap_m2;
  logic [0:0] enc1;
  logic [0:0] enc2;
  //! Implements a serial-input convolutional encoder with constraint length 3.
  // Registered (1-cycle) outputs. Asynchronous reset active-high clears outputs to 0.
  // 2-bit shift register holding the previous two input bits:
  // shift_r[1] = most-recent previous bit (m1), shift_r[0] = previous-2 (m2)
  logic [1:0] shift_r;
  // Combinational helpers: capture single-bit taps before slicing
  assign s_in = data_in;
  assign tap_m1 = shift_r[1];
  assign tap_m2 = shift_r[0];
  // Generator polynomials:
  // g1 = 111 -> enc1 = m0 ^ m1 ^ m2
  // g2 = 101 -> enc2 = m0 ^ m2
  assign enc1 = s_in ^ tap_m1 ^ tap_m2;
  assign enc2 = s_in ^ tap_m2;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1 <= 0;
      encoded_bit2 <= 0;
      shift_r <= 0;
    end else begin
      // Drive registered outputs (visible after the rising edge)
      encoded_bit1 <= enc1;
      encoded_bit2 <= enc2;
      // Update shift register: new state holds current input and previous m1
      shift_r <= {s_in, tap_m1};
    end
  end

endmodule

