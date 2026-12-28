//! ---
//! spec_md: doc/specs/unpack_one_hot.md
//! tags: [unpack, one_hot, sign_extend]
//! ---
//!
//! Unpack_one_hot: Convert packed fields from a 256-bit source into a 512-bit
//! destination under a 3-bit one-hot selector, sign/size controls, and
//! several unpack granularities (1,2,4,8-bit source elements). When a
//! selector path consumes fewer than 256 source bits the low-order source
//! bits are used; when a path requires exactly 256 bits the whole source is
//! consumed. Default falls back to directly assigning source into the
//! low 256 bits of the destination with high bits zeroed.
/// Flexible one-hot unpacker: expands packed source_reg bits into wider
/// destination_reg segments according to one_hot_selector, sign and size.
module unpack_one_hot (
  input logic [0:0] sign,
  input logic [0:0] size,
  input logic [2:0] one_hot_selector,
  input logic [255:0] source_reg,
  output logic [511:0] destination_reg
);

  // 1 = signed, 0 = unsigned
  // used when selector==4 (3'b100)
  // one-hot: 1,2,4
  // Temporary combinational wire (declared at module scope per ARCH rules)
  logic [511:0] tmp;
  always_comb begin
    // re-init tmp for each comb evaluation
    tmp = 0;
    // Selection ladder (one-hot values: 1,2,4)
    if (one_hot_selector == 1) begin
      // 3'b001 -> each 1-bit -> 8-bit lane. Use first 64 source bits.
      for (int i = 0; i <= 63; i++) begin
        tmp[i * 8 +: 8] = sign == 1 ? source_reg[i] == 1 ? 'hFF : 'h0 : source_reg[i] == 1 ? 'h1 : 'h0;
      end
    end else if (one_hot_selector == 2) begin
      // 3'b010 -> each 2-bit -> 8-bit lane. Use first 128 source bits (64 lanes).
      for (int i = 0; i <= 63; i++) begin
        tmp[i * 8 +: 8] = sign == 1 ? {{6{source_reg[i * 2 + 1]}}, source_reg[i * 2 +: 2]} : {6'd0, source_reg[i * 2 +: 2]};
      end
    end else if (one_hot_selector == 4) begin
      // 3'b100 -> size-dependent
      if (size == 1) begin
        // size==1: each 8-bit -> 16-bit lanes (32 lanes)
        for (int i = 0; i <= 31; i++) begin
          tmp[i * 16 +: 16] = sign == 1 ? {{8{source_reg[i * 8 + 7]}}, source_reg[i * 8 +: 8]} : {8'd0, source_reg[i * 8 +: 8]};
        end
      end else begin
        // size==0: each 4-bit -> 8-bit lanes (64 lanes)
        for (int i = 0; i <= 63; i++) begin
          tmp[i * 8 +: 8] = sign == 1 ? {{4{source_reg[i * 4 + 3]}}, source_reg[i * 4 +: 4]} : {4'd0, source_reg[i * 4 +: 4]};
        end
      end
    end else begin
      // Default: directly place source into low 256 bits; upper bits zero.
      tmp[255:0] = source_reg;
    end
    // Drive the output port from the computed temporary.
    destination_reg = tmp;
  end

endmodule

