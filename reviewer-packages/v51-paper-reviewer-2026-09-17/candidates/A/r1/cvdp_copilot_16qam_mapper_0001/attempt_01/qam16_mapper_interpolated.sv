//! ---
//! spec_md: doc/specs/qam16_mapper_interpolated.md
//! tags: [qam16, mapper, interpolation]
//! ---
//!
//! QAM16 mapper with pairwise linear interpolation (combinational).
//!
/// QAM16 mapper with interpolated samples.
///
/// Maps each 4-bit symbol (MSB=I two bits, LSB=Q two bits) to signed
/// constellation levels {-3,-1,1,3} and inserts the arithmetic mean
/// between each consecutive pair. Outputs are packed I and Q buses.
module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic [(N + N / 2) * OUT_WIDTH-1:0] I,
  output logic [(N + N / 2) * OUT_WIDTH-1:0] Q
);

  function automatic logic signed [OUT_WIDTH-1:0] map2_to_level(input logic [1:0] idx);
    logic [2-1:0] arch_idx_base_0;
    logic [1-1:0] arch_idx_base_1;
    logic [1-1:0] arch_idx_base_2;
    logic [2-1:0] arch_idx_base_3;
    if (idx == 0) begin
      arch_idx_base_0 = 3;
      map2_to_level = -$signed({{(OUT_WIDTH-2){arch_idx_base_0[2-1]}}, arch_idx_base_0});
    end else if (idx == 1) begin
      arch_idx_base_1 = 1;
      map2_to_level = -$signed({{(OUT_WIDTH-1){arch_idx_base_1[1-1]}}, arch_idx_base_1});
    end else begin
      if (idx == 2) begin
        arch_idx_base_2 = 1;
        map2_to_level = $signed({{(OUT_WIDTH-1){arch_idx_base_2[1-1]}}, arch_idx_base_2});
      end else begin
        arch_idx_base_3 = 3;
        map2_to_level = $signed({{(OUT_WIDTH-2){arch_idx_base_3[2-1]}}, arch_idx_base_3});
      end
    end
  endfunction
  
  // number of input symbols (must be even)
  // signed output width per sample
  // Packed input bits: N symbols of IN_WIDTH each, little-indexed
  // (symbol 0 occupies bits[IN_WIDTH-1:0]).
  // Packed outputs: (N + N/2) samples each of OUT_WIDTH bits, packed
  // low-index first (sample 0 in bits [OUT_WIDTH-1:0]). Signed values
  // are represented in two's-complement within each OUT_WIDTH field.
  // Intermediate arrays (wires) for combinational construction
  logic signed [N-1:0] [OUT_WIDTH-1:0] mapped_I;
  logic signed [N-1:0] [OUT_WIDTH-1:0] mapped_Q;
  logic signed [N / 2-1:0] [OUT_WIDTH-1:0] interp_I;
  logic signed [N / 2-1:0] [OUT_WIDTH-1:0] interp_Q;
  logic signed [N + N / 2-1:0] [OUT_WIDTH-1:0] out_I_parts;
  logic signed [N + N / 2-1:0] [OUT_WIDTH-1:0] out_Q_parts;
  logic [(N + N / 2) * OUT_WIDTH-1:0] packed_I;
  logic [(N + N / 2) * OUT_WIDTH-1:0] packed_Q;
  // Helper pure function: map 2-bit index to signed OUT_WIDTH value.
  // Combinational logic to build arrays of mapped samples and interpolants,
  // then pack them into the I/Q output buses.
  always_comb begin
    // Extract symbols and map
    for (int i = 0; i <= N - 1; i++) begin
      logic [($bits(bits[i * IN_WIDTH +: IN_WIDTH]))-1:0] arch_idx_base_4;
      logic [($bits(bits[i * IN_WIDTH +: 2]))-1:0] arch_idx_base_5;
      arch_idx_base_4 = bits[i * IN_WIDTH +: IN_WIDTH];
      mapped_I[i] = map2_to_level(arch_idx_base_4[IN_WIDTH - 2 +: 2]);
      arch_idx_base_5 = bits[i * IN_WIDTH +: 2];
      mapped_Q[i] = map2_to_level(arch_idx_base_5[1:0]);
    end
    // Compute interpolated values for each adjacent pair (2*k, 2*k+1)
    for (int k = 0; k <= N / 2 - 1; k++) begin
      logic [($bits($signed(mapped_I[2 * k])))-1:0] arch_idx_base_6;
      logic [($bits($signed(mapped_I[2 * k + 1])))-1:0] arch_idx_base_7;
      logic [($bits($signed(mapped_Q[2 * k])))-1:0] arch_idx_base_8;
      logic [($bits($signed(mapped_Q[2 * k + 1])))-1:0] arch_idx_base_9;
      arch_idx_base_6 = mapped_I[2 * k];
      arch_idx_base_7 = mapped_I[2 * k + 1];
      interp_I[k] = OUT_WIDTH'($signed({{(OUT_WIDTH + 1-($bits($signed(mapped_I[2 * k])))){arch_idx_base_6[($bits($signed(mapped_I[2 * k])))-1]}}, arch_idx_base_6}) + $signed({{(OUT_WIDTH + 1-($bits($signed(mapped_I[2 * k + 1])))){arch_idx_base_7[($bits($signed(mapped_I[2 * k + 1])))-1]}}, arch_idx_base_7}) >>> 1);
      arch_idx_base_8 = mapped_Q[2 * k];
      arch_idx_base_9 = mapped_Q[2 * k + 1];
      interp_Q[k] = OUT_WIDTH'($signed({{(OUT_WIDTH + 1-($bits($signed(mapped_Q[2 * k])))){arch_idx_base_8[($bits($signed(mapped_Q[2 * k])))-1]}}, arch_idx_base_8}) + $signed({{(OUT_WIDTH + 1-($bits($signed(mapped_Q[2 * k + 1])))){arch_idx_base_9[($bits($signed(mapped_Q[2 * k + 1])))-1]}}, arch_idx_base_9}) >>> 1);
      // place parts into the flat parts array
      out_I_parts[3 * k] = $signed(mapped_I[2 * k]);
      out_Q_parts[3 * k] = $signed(mapped_Q[2 * k]);
      out_I_parts[3 * k + 1] = $signed(interp_I[k]);
      out_Q_parts[3 * k + 1] = $signed(interp_Q[k]);
      out_I_parts[3 * k + 2] = $signed(mapped_I[2 * k + 1]);
      out_Q_parts[3 * k + 2] = $signed(mapped_Q[2 * k + 1]);
    end
    // Build packed output by placing part 0 in least-significant OUT_WIDTH bits
    for (int j = 0; j <= (N + N / 2) - 1; j++) begin
      // assign slice (convert signed to unsigned bit-pattern)
      packed_I[j * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(out_I_parts[j]));
      packed_Q[j * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(out_Q_parts[j]));
    end
    // Drive outputs
    I = packed_I;
    Q = packed_Q;
  end

endmodule

