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
    logic signed [OUT_WIDTH + 1-1:0] a_ext;
    logic signed [OUT_WIDTH + 1-1:0] b_ext;
    logic signed [OUT_WIDTH + 1-1:0] sum;
    logic [$bits(map2(ba))-1:0] arch_idx_base_0;
    logic [$bits(map2(bb))-1:0] arch_idx_base_1;
    arch_idx_base_0 = map2(ba);
    a_ext = $signed({{(OUT_WIDTH + 1-$bits(map2(ba))){arch_idx_base_0[$bits(map2(ba))-1]}}, arch_idx_base_0});
    arch_idx_base_1 = map2(bb);
    b_ext = $signed({{(OUT_WIDTH + 1-$bits(map2(bb))){arch_idx_base_1[$bits(map2(bb))-1]}}, arch_idx_base_1});
    sum = (OUT_WIDTH + 1)'(a_ext + b_ext);
    interp_mean2 = OUT_WIDTH'(sum >>> 1);
  endfunction
  
  /// Map 2-bit pair to SInt amplitude: 00->-3, 01->-1, 10->1, 11->3
  // arithmetic right shift by 1 for mean, then truncate to OUT_WIDTH
  // Working nets for assembled packed outputs
  logic [OUT_BITS-1:0] outI_w;
  logic [OUT_BITS-1:0] outQ_w;
  // temporary wires used inside the comb loop
  logic [31:0] idx_a;
  logic [31:0] idx_b;
  logic [IN_WIDTH-1:0] sym_a;
  logic [IN_WIDTH-1:0] sym_b;
  logic signed [OUT_WIDTH-1:0] Ia_s;
  logic signed [OUT_WIDTH-1:0] Qa_s;
  logic signed [OUT_WIDTH-1:0] Ib_s;
  logic signed [OUT_WIDTH-1:0] Qb_s;
  logic signed [OUT_WIDTH-1:0] Ii_s;
  logic signed [OUT_WIDTH-1:0] Qi_s;
  logic [31:0] base;
  logic [31:0] sh0;
  logic [31:0] sh1;
  logic [31:0] sh2;
  // initialize
  // For each pair (a,b) = (2*p, 2*p+1) produce [Ia, Iinterp, Ib] in LSB-first order
  // symbol indices
  // extract symbols by shifting then truncating to IN_WIDTH (LSB-first packing assumed)
  // mapped amplitudes
  // interpolated amplitudes
  // item indices within the packed output: base = p*3 -> items [base + 0, base + 1, base + 2]
  // compute shift amounts (LSB-first packing): place items at lower bits first
  // pack by shifting and OR-ing
  // Drive module outputs
  assign I = outI_w;
  assign Q = outQ_w;
  always_comb begin
    outI_w = 0;
    outQ_w = 0;
    for (int p = 0; p <= PAIRS - 1; p++) begin
      idx_a = 2 * p;
      idx_b = 2 * p + 1;
      sym_a = IN_WIDTH'(bits >> idx_a * IN_WIDTH);
      sym_b = IN_WIDTH'(bits >> idx_b * IN_WIDTH);
      Ia_s = map2(sym_a[IN_WIDTH - 2 +: 2]);
      Qa_s = map2(sym_a[1:0]);
      Ib_s = map2(sym_b[IN_WIDTH - 2 +: 2]);
      Qb_s = map2(sym_b[1:0]);
      Ii_s = interp_mean2(sym_a[IN_WIDTH - 2 +: 2], sym_b[IN_WIDTH - 2 +: 2]);
      Qi_s = interp_mean2(sym_a[1:0], sym_b[1:0]);
      base = p * 3;
      sh0 = 32'(base * OUT_WIDTH);
      sh1 = 32'((base + 1) * OUT_WIDTH);
      sh2 = 32'((base + 2) * OUT_WIDTH);
      outI_w = outI_w | OUT_BITS'($unsigned($unsigned(Ia_s))) << sh0;
      outQ_w = outQ_w | OUT_BITS'($unsigned($unsigned(Qa_s))) << sh0;
      outI_w = outI_w | OUT_BITS'($unsigned($unsigned(Ii_s))) << sh1;
      outQ_w = outQ_w | OUT_BITS'($unsigned($unsigned(Qi_s))) << sh1;
      outI_w = outI_w | OUT_BITS'($unsigned($unsigned(Ib_s))) << sh2;
      outQ_w = outQ_w | OUT_BITS'($unsigned($unsigned(Qb_s))) << sh2;
    end
  end

endmodule

