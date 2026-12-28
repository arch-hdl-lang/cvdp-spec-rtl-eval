//! ---
//! spec_md: doc/specs/priority_encoder_8x3.md
//! tags: [priority-encoder, combinational, encoder]
//! refs: []
//! ---
//! 8-to-3 priority encoder: outputs the binary index (2:0) of the highest-priority asserted bit in 'in'. Highest priority is in[7].
/// 8-to-3 priority encoder (combinational). Selects highest set bit from bit 7 down to 0.
module priority_encoder_8x3 (
  input logic [7:0] in,
  output logic [2:0] out
);

  function automatic logic [2:0] highest_index(input logic [7:0] i);
    logic [2:0] r;
    r = i[7] == 1 ? 7 : i[6] == 1 ? 6 : i[5] == 1 ? 5 : i[4] == 1 ? 4 : i[3] == 1 ? 3 : i[2] == 1 ? 2 : i[1] == 1 ? 1 : i[0] == 1 ? 0 : 0;
    highest_index = r;
  endfunction
  
  //! Priority is MSB-to-LSB: bit7 highest, bit0 lowest. When none set, output defaults to 3'b000.
  /// Helper function: return index of highest set bit (7..0). If no bits set returns 0.
  // Drive combinational output directly from helper
  assign out = highest_index(in);

endmodule

