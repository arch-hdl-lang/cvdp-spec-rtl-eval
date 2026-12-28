// unpack_one_hot.arch
// ARCH implementation of a flexible unpacker per spec
module unpack_one_hot (
  input logic clk,
  input logic rst,
  input logic [0:0] sign,
  input logic [0:0] size,
  input logic [2:0] one_hot_selector,
  input logic [255:0] source_reg,
  output logic [511:0] destination_reg
);

  logic [255:0] zero256;
  // destination_reg is a registered output, reset to zero
  // combinational next-value temporary
  logic [511:0] next;
  // typed zero for upper half assignment
  assign zero256 = 0;
  always_comb begin
    // default initialize to zero
    next = 0;
    // Selector is one-hot: use numeric values (1,2,4)
    unique case (one_hot_selector)
      1: begin
        // 3'b001 -> 1-bit segments -> expand to 8-bit lanes (64 lanes)
        for (int j = 0; j <= 63; j++) begin
          logic [$bits(source_reg[j])-1:0] arch_idx_base_0;
          if (sign == 1) begin
            // sign-extend the 1-bit signed value to 8 bits
            arch_idx_base_0 = source_reg[j];
            next[j * 8 +: 8] = $unsigned($signed({{(8-$bits(source_reg[j])){arch_idx_base_0[$bits(source_reg[j])-1]}}, arch_idx_base_0}));
          end else begin
            next[j * 8 +: 8] = 8'($unsigned(source_reg[j]));
          end
        end
      end
      2: begin
        // 3'b010 -> 2-bit segments -> expand to 8-bit lanes (64 lanes)
        for (int j = 0; j <= 63; j++) begin
          logic [($bits(source_reg[j * 2 +: 2]))-1:0] arch_idx_base_1;
          if (sign == 1) begin
            arch_idx_base_1 = source_reg[j * 2 +: 2];
            next[j * 8 +: 8] = $unsigned($signed({{(8-($bits(source_reg[j * 2 +: 2]))){arch_idx_base_1[($bits(source_reg[j * 2 +: 2]))-1]}}, arch_idx_base_1}));
          end else begin
            next[j * 8 +: 8] = 8'($unsigned(source_reg[j * 2 +: 2]));
          end
        end
      end
      4: begin
        // 3'b100 -> decimal 4: size-dependent behavior
        if (size == 1) begin
          // size=1: treat each 8-bit source segment as 16-bit destination (32 lanes)
          for (int j = 0; j <= 31; j++) begin
            logic [($bits(source_reg[j * 8 +: 8]))-1:0] arch_idx_base_2;
            if (sign == 1) begin
              arch_idx_base_2 = source_reg[j * 8 +: 8];
              next[j * 16 +: 16] = $unsigned($signed({{(16-($bits(source_reg[j * 8 +: 8]))){arch_idx_base_2[($bits(source_reg[j * 8 +: 8]))-1]}}, arch_idx_base_2}));
            end else begin
              next[j * 16 +: 16] = 16'($unsigned(source_reg[j * 8 +: 8]));
            end
          end
        end else begin
          // size=0: treat each 4-bit source segment as 8-bit destination (64 lanes)
          for (int j = 0; j <= 63; j++) begin
            logic [($bits(source_reg[j * 4 +: 4]))-1:0] arch_idx_base_3;
            if (sign == 1) begin
              arch_idx_base_3 = source_reg[j * 4 +: 4];
              next[j * 8 +: 8] = $unsigned($signed({{(8-($bits(source_reg[j * 4 +: 4]))){arch_idx_base_3[($bits(source_reg[j * 4 +: 4]))-1]}}, arch_idx_base_3}));
            end else begin
              next[j * 8 +: 8] = 8'($unsigned(source_reg[j * 4 +: 4]));
            end
          end
        end
      end
      default: begin
        // default: direct assign source_reg into lower half of destination, upper bits zero
        // combine upper zeros with source into full 512-bit word
        next = {zero256, source_reg};
      end
    endcase
  end
  // Register the computed next value into the output (1-cycle latency)
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      destination_reg <= 0;
    end else begin
      destination_reg <= next;
    end
  end

endmodule

