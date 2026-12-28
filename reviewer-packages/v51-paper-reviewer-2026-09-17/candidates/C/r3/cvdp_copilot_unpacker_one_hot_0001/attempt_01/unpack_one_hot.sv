/// unpack_one_hot.arch
///
/// Convert packed data from a 256-bit source into a 512-bit destination
/// under a one-hot selector. Supports signed or unsigned extension and a
/// size-controlled variant for the 3'b100 selector.
module unpack_one_hot (
  input logic sign,
  input logic size,
  input logic [2:0] one_hot_selector,
  input logic [255:0] source_reg,
  output logic [511:0] destination_reg
);

  // Combinational unpacking; destination_reg is driven every cycle from
  // the current source_reg and control inputs. Default result is zero.
  logic [511:0] res;
  always_comb begin
    // clear result before filling lanes
    res = 0;
    // Dispatch on the one-hot selector. Each branch performs a runtime
    // loop over the destination lanes and extracts the corresponding
    // source-field then sign- or zero-extends into the result.
    unique case (one_hot_selector)
      3'd1: begin
        // each 1-bit -> 8-bit lane, 64 lanes (64*8 = 512)
        for (int i = 0; i <= 63; i++) begin
          logic [$bits(source_reg[i])-1:0] arch_idx_base_0;
          if (sign) begin
            arch_idx_base_0 = source_reg[i];
            res[i * 8 +: 8] = $signed({{(8-$bits(source_reg[i])){arch_idx_base_0[$bits(source_reg[i])-1]}}, arch_idx_base_0});
          end else begin
            res[i * 8 +: 8] = 8'($unsigned(source_reg[i]));
          end
        end
      end
      3'd2: begin
        // each 2-bit -> 8-bit lane, 64 lanes (64*8 = 512)
        for (int i = 0; i <= 63; i++) begin
          logic [($bits(source_reg[i * 2 +: 2]))-1:0] arch_idx_base_1;
          if (sign) begin
            arch_idx_base_1 = source_reg[i * 2 +: 2];
            res[i * 8 +: 8] = $signed({{(8-($bits(source_reg[i * 2 +: 2]))){arch_idx_base_1[($bits(source_reg[i * 2 +: 2]))-1]}}, arch_idx_base_1});
          end else begin
            res[i * 8 +: 8] = 8'($unsigned(source_reg[i * 2 +: 2]));
          end
        end
      end
      3'd4: begin
        // size-dependent: size==1 -> 8->16 (32 lanes); size==0 -> 4->8 (64 lanes)
        if (size) begin
          // each 8-bit -> 16-bit lane, 32 lanes (32*16 = 512)
          for (int i = 0; i <= 31; i++) begin
            logic [($bits(source_reg[i * 8 +: 8]))-1:0] arch_idx_base_2;
            if (sign) begin
              arch_idx_base_2 = source_reg[i * 8 +: 8];
              res[i * 16 +: 16] = $signed({{(16-($bits(source_reg[i * 8 +: 8]))){arch_idx_base_2[($bits(source_reg[i * 8 +: 8]))-1]}}, arch_idx_base_2});
            end else begin
              res[i * 16 +: 16] = 16'($unsigned(source_reg[i * 8 +: 8]));
            end
          end
        end else begin
          // each 4-bit -> 8-bit lane, 64 lanes (64*8 = 512)
          for (int i = 0; i <= 63; i++) begin
            logic [($bits(source_reg[i * 4 +: 4]))-1:0] arch_idx_base_3;
            if (sign) begin
              arch_idx_base_3 = source_reg[i * 4 +: 4];
              res[i * 8 +: 8] = $signed({{(8-($bits(source_reg[i * 4 +: 4]))){arch_idx_base_3[($bits(source_reg[i * 4 +: 4]))-1]}}, arch_idx_base_3});
            end else begin
              res[i * 8 +: 8] = 8'($unsigned(source_reg[i * 4 +: 4]));
            end
          end
        end
      end
      default: begin
        // default: fall back to a direct, zero-extended placement of the
        // 256-bit source into the low bits of the 512-bit destination.
        res = 512'($unsigned(source_reg));
      end
    endcase
    destination_reg = res;
  end

endmodule

