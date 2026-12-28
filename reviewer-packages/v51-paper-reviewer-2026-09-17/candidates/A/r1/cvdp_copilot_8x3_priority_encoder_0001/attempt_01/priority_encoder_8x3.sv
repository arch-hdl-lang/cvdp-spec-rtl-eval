//! ---
//! spec_md: doc/specs/priority_encoder_8x3.md
//! tags: [priority_encoder, combinational, encoder]
//! refs: []
//! ---
//!
//! 8-to-3 priority encoder: outputs binary index (2:0) of the highest set bit
//! in the 8-bit input vector `in` (bit 7 highest priority). Defaults to 3'b000
//! when `in` is all zeros.
/// 8-to-3 priority encoder (combinational).
///
/// Picks the index of the highest-priority asserted bit (7 down to 0).
module priority_encoder_8x3 (
  output logic [2:0] out,
  input logic [7:0] in
);

  //! Combinational priority logic: evaluate from bit 7 down to 0 and
  //! drive `out` with the binary index of the first asserted bit.
  always_comb begin
    if (in[7]) begin
      out = 7;
    end else if (in[6]) begin
      out = 6;
    end else if (in[5]) begin
      out = 5;
    end else if (in[4]) begin
      out = 4;
    end else if (in[3]) begin
      out = 3;
    end else if (in[2]) begin
      out = 2;
    end else if (in[1]) begin
      out = 1;
    end else if (in[0]) begin
      out = 0;
    end else begin
      out = 0;
    end
  end

endmodule

