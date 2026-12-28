//! ---
//! spec_md: doc/specs/unpack_one_hot.md
//! tags: [unpack, one_hot, sign_extend]
//! refs:
//!   - "cvdp_copilot_unpacker_one_hot_0001"
//! ---
//!
//! Unpack and sign/zero-extend segments from a 256-bit source into a 512-bit
//! destination according to a 3-bit one-hot selector and a size flag.
/// Flexible unpacker: expands packed fields from `source_reg` into
/// byte-aligned lanes in `destination_reg` under one-hot control.
module unpack_one_hot (
  input logic [0:0] sign,
  input logic [0:0] size,
  input logic [2:0] one_hot_selector,
  input logic [255:0] source_reg,
  output logic [511:0] destination_reg
);

  // 64-byte vector to build the 512-bit destination
  logic [63:0] [7:0] byte_lane;
  logic [511:0] tmp_dest;
  // Combinational logic: compute each byte lane based on selector/size
  always_comb begin
    // Assign each byte lane according to the active mode
    for (int i = 0; i <= 64 - 1; i++) begin
      logic [$bits(source_reg[i])-1:0] arch_idx_base_0;
      logic [($bits(source_reg[i * 2 +: 2]))-1:0] arch_idx_base_1;
      logic [($bits(source_reg[(i / 2) * 8 +: 8]))-1:0] arch_idx_base_3;
      logic [16-1:0] arch_idx_base_2;
      logic [16-1:0] arch_idx_base_4;
      logic [($bits(source_reg[(i / 2) * 8 +: 8]))-1:0] arch_idx_base_6;
      logic [16-1:0] arch_idx_base_5;
      logic [16-1:0] arch_idx_base_7;
      logic [($bits(source_reg[i * 4 +: 4]))-1:0] arch_idx_base_8;
      unique case (one_hot_selector)
        3'd1: begin
          // each 1-bit -> 8-bit (use 64 LSB bits of source)
          if (sign == 1) begin
            arch_idx_base_0 = source_reg[i];
            byte_lane[i] = $unsigned($signed({{(8-$bits(source_reg[i])){arch_idx_base_0[$bits(source_reg[i])-1]}}, arch_idx_base_0}));
          end else begin
            byte_lane[i] = 8'($unsigned(source_reg[i]));
          end
        end
        3'd2: begin
          // each 2-bit -> 8-bit (use 128 LSB bits of source)
          if (sign == 1) begin
            arch_idx_base_1 = source_reg[i * 2 +: 2];
            byte_lane[i] = $unsigned($signed({{(8-($bits(source_reg[i * 2 +: 2]))){arch_idx_base_1[($bits(source_reg[i * 2 +: 2]))-1]}}, arch_idx_base_1}));
          end else begin
            byte_lane[i] = 8'($unsigned(source_reg[i * 2 +: 2]));
          end
        end
        3'd4: begin
          // size-dependent: size==1 -> 8-bit -> 16-bit words; size==0 -> 4-bit -> 8-bit
          if (size == 1) begin
            if (i % 2 == 0) begin
              arch_idx_base_3 = source_reg[(i / 2) * 8 +: 8];
              arch_idx_base_2 = $unsigned($signed({{(16-($bits(source_reg[(i / 2) * 8 +: 8]))){arch_idx_base_3[($bits(source_reg[(i / 2) * 8 +: 8]))-1]}}, arch_idx_base_3}));
              arch_idx_base_4 = 16'($unsigned(source_reg[(i / 2) * 8 +: 8]));
              byte_lane[i] = sign == 1 ? arch_idx_base_2[7:0] : arch_idx_base_4[7:0];
            end else begin
              arch_idx_base_6 = source_reg[(i / 2) * 8 +: 8];
              arch_idx_base_5 = $unsigned($signed({{(16-($bits(source_reg[(i / 2) * 8 +: 8]))){arch_idx_base_6[($bits(source_reg[(i / 2) * 8 +: 8]))-1]}}, arch_idx_base_6}));
              arch_idx_base_7 = 16'($unsigned(source_reg[(i / 2) * 8 +: 8]));
              byte_lane[i] = sign == 1 ? arch_idx_base_5[15:8] : arch_idx_base_7[15:8];
            end
          end else if (sign == 1) begin
            arch_idx_base_8 = source_reg[i * 4 +: 4];
            byte_lane[i] = $unsigned($signed({{(8-($bits(source_reg[i * 4 +: 4]))){arch_idx_base_8[($bits(source_reg[i * 4 +: 4]))-1]}}, arch_idx_base_8}));
          end else begin
            byte_lane[i] = 8'($unsigned(source_reg[i * 4 +: 4]));
          end
        end
        default: begin
          // default: direct map lower 32 bytes of source into low half; rest zero
          if (i < 32) begin
            byte_lane[i] = source_reg[i * 8 +: 8];
          end else begin
            byte_lane[i] = 8'd0;
          end
        end
      endcase
    end
    // Assemble the 64 byte lanes into the 512-bit destination (LSB: byte 0)
    tmp_dest = 0;
    for (int i = 0; i <= 64 - 1; i++) begin
      tmp_dest = tmp_dest | 512'($unsigned(byte_lane[i])) << i * 8;
    end
    // Drive output
    destination_reg = tmp_dest;
  end

endmodule

