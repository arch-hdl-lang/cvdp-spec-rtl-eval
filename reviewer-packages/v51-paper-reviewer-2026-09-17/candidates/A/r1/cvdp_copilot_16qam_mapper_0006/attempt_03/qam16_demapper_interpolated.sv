//! ---
//! spec_md: doc/specs/qam16_demapper_interpolated.md
//! tags: [qam16, demapper, interpolated, error-detect]
//! ---
//!
//! QAM16 demapper that decodes packed I/Q inputs with interpolated samples
//! and flags interpolation errors when interpolated values deviate beyond a threshold.
/// Combinational QAM16 demapper with interpolated-sample error detection.
module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  parameter int ERROR_THRESHOLD = 1,
  localparam int M = N + N / 2,
  localparam int IN_EXT = IN_WIDTH + 1,
  localparam int OUT_BITS = N * OUT_WIDTH,
  localparam int IDX_W = $clog2(M)
) (
  input logic [(N + N / 2) * IN_WIDTH-1:0] I,
  input logic [(N + N / 2) * IN_WIDTH-1:0] Q,
  output logic [N * OUT_WIDTH-1:0] bits,
  output logic [0:0] error_flag
);

  function automatic logic signed [IN_WIDTH-1:0] sample(input logic [(N + N / 2) * IN_WIDTH-1:0] vec, input logic [IDX_W-1:0] idx);
    sample = $signed(vec[idx * IN_WIDTH +: IN_WIDTH]);
  endfunction
  
  function automatic logic [IN_EXT-1:0] abs_u(input logic signed [IN_EXT-1:0] x);
    if (x < 0) begin
      abs_u = $unsigned(-x);
    end else begin
      abs_u = $unsigned(x);
    end
  endfunction
  
  function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] v);
    if (v == -3) begin
      map_level = 0;
    end else if (v == -1) begin
      map_level = 1;
    end else begin
      if (v == 1) begin
        map_level = 2;
      end else begin
        map_level = 3;
      end
    end
  endfunction
  
  logic [IN_EXT-1:0] THR;
  //! Interpolated-value absolute-difference threshold (signed, same scale)
  // Packed input buses: M = N + N/2 samples, each IN_WIDTH bits (signed)
  // Packed output: N symbols × OUT_WIDTH bits
  // Local sizes
  // width for sums/diffs
  // typed threshold matching extended width (derive from param)
  assign THR = IN_EXT'(ERROR_THRESHOLD);
  // Temporary combinational accumulators
  logic [OUT_BITS-1:0] tmp_bits;
  logic err_any;
  // helper: extract signed sample using variable part-select
  // helper: absolute value (signed -> unsigned) at extended width
  // Map a signed IN_WIDTH sample to 2-bit level code per spec:
  // -3 -> 00, -1 -> 01, 1 -> 10, 3 -> 11. Fall back by range if exact match missing.
  // Combinational data-path: compute error flag and pack outputs
  // initialize
  // process groups of 3 samples: mapped, interpolated, mapped
  // compute absolute diff for I dimension and OR into err_any
  // compute absolute diff for Q dimension and OR into err_any
  // map the two mapped symbols (positions 0 and 2) into 4-bit outputs and place into proper slots
  // NOTE: place symbol chunks in increasing index order (symbol 0 at lowest-index chunk)
  // drive outputs
  assign bits = tmp_bits;
  assign error_flag = err_any ? 1 : 0;
  always_comb begin
    tmp_bits = 0;
    err_any = 1'b0;
    for (int g = 0; g <= N / 2 - 1; g++) begin
      logic [($bits(sample(I, IDX_W'($unsigned(g * 3 + 1)))))-1:0] arch_idx_base_0;
      logic [($bits(sample(I, IDX_W'($unsigned(g * 3 + 0)))))-1:0] arch_idx_base_1;
      logic [($bits(sample(I, IDX_W'($unsigned(g * 3 + 2)))))-1:0] arch_idx_base_2;
      logic [($bits(sample(Q, IDX_W'($unsigned(g * 3 + 1)))))-1:0] arch_idx_base_3;
      logic [($bits(sample(Q, IDX_W'($unsigned(g * 3 + 0)))))-1:0] arch_idx_base_4;
      logic [($bits(sample(Q, IDX_W'($unsigned(g * 3 + 2)))))-1:0] arch_idx_base_5;
      arch_idx_base_0 = sample(I, IDX_W'($unsigned(g * 3 + 1)));
      arch_idx_base_1 = sample(I, IDX_W'($unsigned(g * 3 + 0)));
      arch_idx_base_2 = sample(I, IDX_W'($unsigned(g * 3 + 2)));
      err_any = err_any || abs_u($signed({{(IN_EXT-($bits(sample(I, IDX_W'($unsigned(g * 3 + 1)))))){arch_idx_base_0[($bits(sample(I, IDX_W'($unsigned(g * 3 + 1)))))-1]}}, arch_idx_base_0}) - ($signed({{(IN_EXT-($bits(sample(I, IDX_W'($unsigned(g * 3 + 0)))))){arch_idx_base_1[($bits(sample(I, IDX_W'($unsigned(g * 3 + 0)))))-1]}}, arch_idx_base_1}) + $signed({{(IN_EXT-($bits(sample(I, IDX_W'($unsigned(g * 3 + 2)))))){arch_idx_base_2[($bits(sample(I, IDX_W'($unsigned(g * 3 + 2)))))-1]}}, arch_idx_base_2}) >>> 1)) > THR;
      arch_idx_base_3 = sample(Q, IDX_W'($unsigned(g * 3 + 1)));
      arch_idx_base_4 = sample(Q, IDX_W'($unsigned(g * 3 + 0)));
      arch_idx_base_5 = sample(Q, IDX_W'($unsigned(g * 3 + 2)));
      err_any = err_any || abs_u($signed({{(IN_EXT-($bits(sample(Q, IDX_W'($unsigned(g * 3 + 1)))))){arch_idx_base_3[($bits(sample(Q, IDX_W'($unsigned(g * 3 + 1)))))-1]}}, arch_idx_base_3}) - ($signed({{(IN_EXT-($bits(sample(Q, IDX_W'($unsigned(g * 3 + 0)))))){arch_idx_base_4[($bits(sample(Q, IDX_W'($unsigned(g * 3 + 0)))))-1]}}, arch_idx_base_4}) + $signed({{(IN_EXT-($bits(sample(Q, IDX_W'($unsigned(g * 3 + 2)))))){arch_idx_base_5[($bits(sample(Q, IDX_W'($unsigned(g * 3 + 2)))))-1]}}, arch_idx_base_5}) >>> 1)) > THR;
      tmp_bits[2 * g * OUT_WIDTH +: OUT_WIDTH] = $unsigned({map_level(sample(I, IDX_W'($unsigned(g * 3 + 0)))), map_level(sample(Q, IDX_W'($unsigned(g * 3 + 0))))});
      tmp_bits[(2 * g + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned({map_level(sample(I, IDX_W'($unsigned(g * 3 + 2)))), map_level(sample(Q, IDX_W'($unsigned(g * 3 + 2))))});
    end
  end

endmodule

