//! ---
//! spec_md: doc/specs/priority_encoder_8x3.md
//! tags: [priority-encoder, combinational, encoder]
//! refs: []
//! ---
//!
//! 8-to-3 priority encoder: outputs the binary index (2:0) of the highest-priority
//! asserted bit on the 8-bit input vector `in` (bit 7 highest priority). Defaults to 0
//! when no bits are set.
/// 8-to-3 priority encoder (bit7 highest priority)
module priority_encoder_8x3 (
  input logic [7:0] in,
  output logic [2:0] out
);

  //! Combinational priority encoder: choose the index of the highest set bit (7 down to 0).
  // internal combinational wire carrying the selected code
  logic [2:0] code;
  // default when no input bits are set
  // drive the output port combinationally
  assign out = code;
  always_comb begin
    code = 0;
    if (in[7] == 1) begin
      code = 7;
    end else if (in[6] == 1) begin
      code = 6;
    end else if (in[5] == 1) begin
      code = 5;
    end else if (in[4] == 1) begin
      code = 4;
    end else if (in[3] == 1) begin
      code = 3;
    end else if (in[2] == 1) begin
      code = 2;
    end else if (in[1] == 1) begin
      code = 1;
    end else if (in[0] == 1) begin
      code = 0;
    end else begin
      code = 0;
    end
  end

endmodule

