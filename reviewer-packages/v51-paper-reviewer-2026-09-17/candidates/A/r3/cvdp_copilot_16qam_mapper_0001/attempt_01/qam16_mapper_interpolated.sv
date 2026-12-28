//! ---
//! spec_md: doc/specs/qam16_mapper_interpolated.md
//! tags: [qam16, mapper, interpolation]
//! ---
//!
//! QAM16 mapper with pairwise interpolation (combinational). Maps N 4-bit
//! symbols (MSB -> I, LSB -> Q) into signed levels {-3,-1,1,3} and inserts
//! the arithmetic mean between each adjacent pair. Outputs are packed I and
//! Q buses with OUT_WIDTH-sized signed lanes.
/// QAM16 mapper with interpolation.
module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3,
  localparam int PAIRS = N / 2,
  localparam int OUT_COUNT = N + PAIRS,
  localparam int OUT_TOTAL_W = OUT_COUNT * OUT_WIDTH
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic signed [OUT_TOTAL_W-1:0] I,
  output logic signed [OUT_TOTAL_W-1:0] Q
);

  function automatic logic signed [OUT_WIDTH-1:0] map2_to_level(input logic [1:0] code);
    logic signed [OUT_WIDTH-1:0] lvl;
    lvl = code == 0 ? -3 : code == 1 ? -1 : code == 2 ? 1 : 3;
    map2_to_level = lvl;
  endfunction
  
  // Derived constants
  // mapped + interpolated per pair
  // Pack outputs as signed bit-vectors: each OUT_WIDTH slice is a two's-complement signed value
  //! Map 2-bit symbol to QAM16 level: 00->-3, 01->-1, 10->1, 11->3
  // Internal vector storage for per-symbol mapped lanes and interpolants
  logic signed [N-1:0] [OUT_WIDTH-1:0] mappedI;
  logic signed [N-1:0] [OUT_WIDTH-1:0] mappedQ;
  logic signed [PAIRS-1:0] [OUT_WIDTH-1:0] i_interp;
  logic signed [PAIRS-1:0] [OUT_WIDTH-1:0] q_interp;
  logic [OUT_TOTAL_W-1:0] I_tmp;
  logic [OUT_TOTAL_W-1:0] Q_tmp;
  // Combinational logic that fills mapped values, interpolants, and packs outputs
  always_comb begin
    // Map each input symbol to I/Q
    for (int i = 0; i <= N - 1; i++) begin
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_0;
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_1;
      arch_idx_base_0 = bits[i * IN_WIDTH +: IN_WIDTH];
      mappedI[i] = map2_to_level(arch_idx_base_0[IN_WIDTH - 2 +: 2]);
      arch_idx_base_1 = bits[i * IN_WIDTH +: IN_WIDTH];
      mappedQ[i] = map2_to_level(arch_idx_base_1[1:0]);
    end
    // Interpolate each adjacent pair
    for (int p = 0; p <= PAIRS - 1; p++) begin
      logic [($bits($signed(mappedI[p * 2])))-1:0] arch_idx_base_2;
      logic [($bits($signed(mappedI[p * 2 + 1])))-1:0] arch_idx_base_3;
      logic [($bits($signed(mappedQ[p * 2])))-1:0] arch_idx_base_4;
      logic [($bits($signed(mappedQ[p * 2 + 1])))-1:0] arch_idx_base_5;
      // arithmetic mean computed directly
      arch_idx_base_2 = mappedI[p * 2];
      arch_idx_base_3 = mappedI[p * 2 + 1];
      i_interp[p] = OUT_WIDTH'($signed({{(OUT_WIDTH + 1-($bits($signed(mappedI[p * 2])))){arch_idx_base_2[($bits($signed(mappedI[p * 2])))-1]}}, arch_idx_base_2}) + $signed({{(OUT_WIDTH + 1-($bits($signed(mappedI[p * 2 + 1])))){arch_idx_base_3[($bits($signed(mappedI[p * 2 + 1])))-1]}}, arch_idx_base_3}) >>> 1);
      arch_idx_base_4 = mappedQ[p * 2];
      arch_idx_base_5 = mappedQ[p * 2 + 1];
      q_interp[p] = OUT_WIDTH'($signed({{(OUT_WIDTH + 1-($bits($signed(mappedQ[p * 2])))){arch_idx_base_4[($bits($signed(mappedQ[p * 2])))-1]}}, arch_idx_base_4}) + $signed({{(OUT_WIDTH + 1-($bits($signed(mappedQ[p * 2 + 1])))){arch_idx_base_5[($bits($signed(mappedQ[p * 2 + 1])))-1]}}, arch_idx_base_5}) >>> 1);
    end
    // Pack parts into temporary wide unsigned vectors by variable part-select (start +: width)
    // Order per pair: mapped(a), interp, mapped(b)
    for (int p = 0; p <= PAIRS - 1; p++) begin
      for (int k = 0; k <= 2; k++) begin
        I_tmp[OUT_TOTAL_W - (p * 3 + k + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(k == 0 ? $signed(mappedI[p * 2]) : k == 1 ? $signed(i_interp[p]) : $signed(mappedI[p * 2 + 1]));
        Q_tmp[OUT_TOTAL_W - (p * 3 + k + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(k == 0 ? $signed(mappedQ[p * 2]) : k == 1 ? $signed(q_interp[p]) : $signed(mappedQ[p * 2 + 1]));
      end
    end
    // assign final signed outputs by reinterpreting the packed unsigned bits as signed
    I = $signed(I_tmp);
    Q = $signed(Q_tmp);
  end

endmodule

