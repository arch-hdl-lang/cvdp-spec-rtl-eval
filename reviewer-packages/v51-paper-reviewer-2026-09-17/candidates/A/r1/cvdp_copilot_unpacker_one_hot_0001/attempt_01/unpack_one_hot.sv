//! ---
//! spec_md: doc/specs/unpack_one_hot.md
//! tags: [unpack, one_hot, sign_extend]
//! ---
//!
//! Unpack wide/packed fields from a 256-bit source into a 512-bit destination
//! according to a 3-bit one-hot selector. Supports signed/unsigned extension
//! and a size override for one selector value.
/// Unpack one-hot: converts packed elements in `source_reg` into a wider
/// `destination_reg` under one-hot selection and sign control.
module unpack_one_hot (
  input logic sign,
  input logic size,
  input logic [2:0] one_hot_selector,
  input logic [255:0] source_reg,
  output logic [511:0] destination_reg
);

  // 1 = signed extend, 0 = zero extend
  // size control used when one_hot_selector == 3'b100
  // one-hot selector: 001, 010, or 100
  // packed source data
  // unpacked destination
  // internal combinational driver for the output
  logic [511:0] dest;
  // default: zero the destination
  // 1-bit inputs -> 8-bit outputs, use lower 64 bits of source_reg
  // 2-bit inputs -> 8-bit outputs, use lower 128 bits of source_reg
  // in=8 -> out=16, lanes=32
  // in=4 -> out=8, lanes=64
  // default: directly place the 256-bit source into the low half of dest
  // drive the output port with the computed combinational value
  assign destination_reg = dest;
  always_comb begin
    dest = 0;
    unique case (one_hot_selector)
      3'd1: begin
        for (int i = 0; i <= 63; i++) begin
          dest[i * 8 +: 8] = sign ? {{7{source_reg[i * 1 +: 1]}}, source_reg[i * 1 +: 1]} : {{7{1'd0}}, source_reg[i * 1 +: 1]};
        end
      end
      3'd2: begin
        for (int i = 0; i <= 63; i++) begin
          logic [($bits(source_reg[i * 2 +: 2]))-1:0] arch_idx_base_0;
          arch_idx_base_0 = source_reg[i * 2 +: 2];
          dest[i * 8 +: 8] = sign ? {{6{arch_idx_base_0[1]}}, source_reg[i * 2 +: 2]} : {{6{1'd0}}, source_reg[i * 2 +: 2]};
        end
      end
      3'd4: begin
        if (size) begin
          for (int i = 0; i <= 31; i++) begin
            logic [($bits(source_reg[i * 8 +: 8]))-1:0] arch_idx_base_1;
            arch_idx_base_1 = source_reg[i * 8 +: 8];
            dest[i * 16 +: 16] = sign ? {{8{arch_idx_base_1[7]}}, source_reg[i * 8 +: 8]} : {{8{1'd0}}, source_reg[i * 8 +: 8]};
          end
        end else begin
          for (int i = 0; i <= 63; i++) begin
            logic [($bits(source_reg[i * 4 +: 4]))-1:0] arch_idx_base_2;
            arch_idx_base_2 = source_reg[i * 4 +: 4];
            dest[i * 8 +: 8] = sign ? {{4{arch_idx_base_2[3]}}, source_reg[i * 4 +: 4]} : {{4{1'd0}}, source_reg[i * 4 +: 4]};
          end
        end
      end
      default: begin
        dest[0 +: 256] = source_reg;
      end
    endcase
  end

endmodule

