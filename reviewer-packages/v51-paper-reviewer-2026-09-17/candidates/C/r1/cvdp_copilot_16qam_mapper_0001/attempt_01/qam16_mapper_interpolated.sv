module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3,
  parameter int PAIRS = N / 2
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic [(N + PAIRS) * OUT_WIDTH-1:0] I,
  output logic [(N + PAIRS) * OUT_WIDTH-1:0] Q
);

  // Packed input bits and packed outputs (dependent on N and OUT_WIDTH)
  // outputs are driven by the mapping loop below (combinational)
  // map each input symbol into i_sym/q_sym vectors
  logic signed [N-1:0] [OUT_WIDTH-1:0] i_sym;
  logic signed [N-1:0] [OUT_WIDTH-1:0] q_sym;
  always_comb begin
    for (int i = 0; i <= N - 1; i++) begin
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_0;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_1;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_2;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_3;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_4;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_5;
      // extract msb/lsb and map to signed levels
      arch_idx_base_0 = bits[i * IN_WIDTH +: IN_WIDTH];
      arch_idx_base_1 = bits[i * IN_WIDTH +: IN_WIDTH];
      arch_idx_base_2 = bits[i * IN_WIDTH +: IN_WIDTH];
      i_sym[i] = arch_idx_base_0[IN_WIDTH - 2 +: 2] == 0 ? -3 : arch_idx_base_1[IN_WIDTH - 2 +: 2] == 1 ? -1 : arch_idx_base_2[IN_WIDTH - 2 +: 2] == 2 ? 1 : 3;
      arch_idx_base_3 = bits[i * IN_WIDTH +: IN_WIDTH];
      arch_idx_base_4 = bits[i * IN_WIDTH +: IN_WIDTH];
      arch_idx_base_5 = bits[i * IN_WIDTH +: IN_WIDTH];
      q_sym[i] = arch_idx_base_3[1:0] == 0 ? -3 : arch_idx_base_4[1:0] == 1 ? -1 : arch_idx_base_5[1:0] == 2 ? 1 : 3;
    end
  end
  // pack outputs and compute interpolations
  always_comb begin
    for (int p = 0; p <= PAIRS - 1; p++) begin
      logic [($bits(($signed($signed(i_sym[p * 2])) + $signed($signed(i_sym[p * 2 + 1]))) / 2))-1:0] arch_idx_base_6;
      logic [($bits(($signed($signed(q_sym[p * 2])) + $signed($signed(q_sym[p * 2 + 1]))) / 2))-1:0] arch_idx_base_7;
      I[(p * 3 + 0) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(i_sym[p * 2]));
      I[(p * 3 + 2) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(i_sym[p * 2 + 1]));
      arch_idx_base_6 = ($signed($signed(i_sym[p * 2])) + $signed($signed(i_sym[p * 2 + 1]))) / 2;
      I[(p * 3 + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(arch_idx_base_6[OUT_WIDTH - 1:0]);
      Q[(p * 3 + 0) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(q_sym[p * 2]));
      Q[(p * 3 + 2) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(q_sym[p * 2 + 1]));
      arch_idx_base_7 = ($signed($signed(q_sym[p * 2])) + $signed($signed(q_sym[p * 2 + 1]))) / 2;
      Q[(p * 3 + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(arch_idx_base_7[OUT_WIDTH - 1:0]);
    end
  end

endmodule

