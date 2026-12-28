//! ---
//! spec_md: doc/specs/convolutional_encoder.md
//! tags: [convolutional, convolutional-encoder, rate-1/2]
//! refs:
//! ---
//!
//! 2-bit rate-1/2 convolutional encoder, constraint length K=3.
//! g1(x)=x^2 + x + 1 (111) -> encoded_bit1
//! g2(x)=x^2 + 1       (101) -> encoded_bit2
/// Convolutional encoder (K=3, g1=111, g2=101).
///
/// Serial-input encoder producing two encoded bits per input bit.
module convolutional_encoder (
  input logic clk,
  input logic rst,
  input logic [0:0] data_in,
  output logic [0:0] encoded_bit1,
  output logic [0:0] encoded_bit2
);

  logic [0:0] out1;
  logic [0:0] out2;
  // 2-bit shift register holds previous two input bits:
  // sr[1] = most recent previous bit (u_{n-1}), sr[0] = u_{n-2}
  logic [1:0] sr;
  // combinational views of the encoded outputs (derive from current input + sr)
  assign out1 = data_in ^ sr[1] ^ sr[0];
  // g1 = 111
  assign out2 = data_in ^ sr[0];
  // g2 = 101 (current xor oldest)
  // Use default sequential domain on the clk rising edge
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      encoded_bit1 <= 0;
      encoded_bit2 <= 0;
    end else begin
      // Asynchronous active-high reset: clear shift register and outputs
      if (rst) begin
      end else begin
        // encoded_bit ports are pipe_reg with reset clause; they are reset automatically
        // update registered outputs (1-cycle latency) with combinational logic
        encoded_bit1 <= out1;
        encoded_bit2 <= out2;
      end
      // shift the register: newest bit enters sr[1], older moves to sr[0]
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      sr <= 0;
    end else begin
      sr <= {data_in, sr[1]};
    end
  end

endmodule

