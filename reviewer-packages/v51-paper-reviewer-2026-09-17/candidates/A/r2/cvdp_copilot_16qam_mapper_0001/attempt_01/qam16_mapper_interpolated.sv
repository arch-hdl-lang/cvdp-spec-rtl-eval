//! ---
//! spec_md: doc/specs/qam16_mapper_interpolated.md
//! tags: [qam16, mapper, interpolation]
//! ---
//!
//! QAM16 mapper with pairwise interpolation. Maps N 4-bit symbols (MSB->I, LSB->Q)
//! into signed OUT_WIDTH-bit samples and inserts interpolated samples between every
//! pair (mean of the two samples). Combinational, no clock or reset.
/// QAM16 mapper with interpolated samples (combinational).
module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3,
  localparam int PAIRS = N / 2,
  localparam int OUT_ITEMS = N + PAIRS,
  localparam int OUT_BITS = OUT_ITEMS * OUT_WIDTH
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic [OUT_BITS-1:0] I,
  output logic [OUT_BITS-1:0] Q
);

  function automatic logic signed [OUT_WIDTH-1:0] map2(input logic [1:0] b);
    if (b == 0) begin
      map2 = -3;
    end else if (b == 1) begin
      map2 = -1;
    end else begin
      if (b == 2) begin
        map2 = 1;
      end else begin
        map2 = 3;
      end
    end
  endfunction
  
  function automatic logic signed [OUT_WIDTH-1:0] interp_mean2(input logic [1:0] ba, input logic [1:0] bb);
    logic signed [OUT_WIDTH + 1-1:0] sum;
    logic [$bits(map2(ba))-1:0] arch_idx_base_0;
    logic [$bits(map2(bb))-1:0] arch_idx_base_1;
    arch_idx_base_0 = map2(ba);
    arch_idx_base_1 = map2(bb);
    sum = (OUT_WIDTH + 1)'($signed({{(OUT_WIDTH + 1-$bits(map2(ba))){arch_idx_base_0[$bits(map2(ba))-1]}}, arch_idx_base_0}) + $signed({{(OUT_WIDTH + 1-$bits(map2(bb))){arch_idx_base_1[$bits(map2(bb))-1]}}, arch_idx_base_1}));
    interp_mean2 = OUT_WIDTH'(sum >>> 1);
  endfunction
  
  /// Map 2-bit pair to SInt amplitude: 00->-3, 01->-1, 10->1, 11->3
  // Working nets for assembled packed outputs
  logic [OUT_BITS-1:0] outI_w;
  logic [OUT_BITS-1:0] outQ_w;
  // initialize
  // For each pair (a,b) = (2*p, 2*p+1) produce [Ia, Iinterp, Ib]
  // symbol indices
  // assign Ia and Qa (item index = p*3)
  // interpolated values: arithmetic mean of the two samples (item index = p*3+1)
  // assign Ib and Qb (item index = p*3+2)
  // Drive module outputs
  assign I = outI_w;
  assign Q = outQ_w;
  always_comb begin
    outI_w = 0;
    outQ_w = 0;
    for (int p = 0; p <= PAIRS - 1; p++) begin
      logic [($bits(bits[(2 * p + 1) * IN_WIDTH - 1:2 * p * IN_WIDTH]))-1:0] arch_idx_base_2;
      arch_idx_base_2 = bits[(2 * p + 1) * IN_WIDTH - 1:2 * p * IN_WIDTH];
      outI_w[(OUT_BITS - 1) - p * 3 * OUT_WIDTH:OUT_BITS - (p * 3 + 1) * OUT_WIDTH] = $unsigned(map2(arch_idx_base_2[IN_WIDTH - 2 +: 2]));
      outQ_w[(OUT_BITS - 1) - p * 3 * OUT_WIDTH:OUT_BITS - (p * 3 + 1) * OUT_WIDTH] = $unsigned(map2(bits[2 * p * IN_WIDTH +: 2]));
      outI_w[(OUT_BITS - 1) - (p * 3 + 1) * OUT_WIDTH:OUT_BITS - (p * 3 + 1 + 1) * OUT_WIDTH] = $unsigned(interp_mean2(bits[(2 * p + 1) * IN_WIDTH - 2 +: 2], bits[(2 * p + 2) * IN_WIDTH - 2 +: 2]));
      outQ_w[(OUT_BITS - 1) - (p * 3 + 1) * OUT_WIDTH:OUT_BITS - (p * 3 + 1 + 1) * OUT_WIDTH] = $unsigned(interp_mean2(bits[2 * p * IN_WIDTH +: 2], bits[(2 * p + 1) * IN_WIDTH +: 2]));
      outI_w[(OUT_BITS - 1) - (p * 3 + 2) * OUT_WIDTH:OUT_BITS - (p * 3 + 2 + 1) * OUT_WIDTH] = $unsigned(map2(bits[(2 * p + 2) * IN_WIDTH - 2 +: 2]));
      outQ_w[(OUT_BITS - 1) - (p * 3 + 2) * OUT_WIDTH:OUT_BITS - (p * 3 + 2 + 1) * OUT_WIDTH] = $unsigned(map2(bits[(2 * p + 1) * IN_WIDTH +: 2]));
    end
  end

endmodule

