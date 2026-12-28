//! ---
//! spec_md: doc/specs/qam16_demapper_interpolated.md
//! tags: [qam16, demapper, 16qam, interpolation]
//! ---
//!
//! 16-QAM demapper with interpolated-value error detection.
//!
/// QAM16 demapper (combinational).
///
/// Converts packed I/Q samples (signed IN_WIDTH-bit segments) into N OUT_WIDTH-bit symbols
/// and raises an error flag when interpolated samples differ from the average of their
/// surrounding mapped samples by more than ERROR_THRESHOLD.
module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  localparam int M = N + N / 2,
  localparam int BITS_W = N * OUT_WIDTH,
  localparam int ERROR_THRESHOLD = 1
) (
  input logic [M * IN_WIDTH-1:0] I,
  input logic [M * IN_WIDTH-1:0] Q,
  output logic [BITS_W-1:0] bits,
  output logic error_flag
);

  function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] v);
    if (v <= -(1 << IN_WIDTH - 1) + 1) begin
      map_level = 0;
    end else if (v < 0) begin
      if (v <= -2) begin
        map_level = 0;
      end else begin
        map_level = 1;
      end
    end else begin
      if (v == 0) begin
        map_level = 2;
      end else if (v >= 2) begin
        map_level = 3;
      end else begin
        map_level = 2;
      end
    end
  endfunction
  
  // total number of input samples (mapped + interpolated)
  //! Implementation notes: input is packed as M contiguous signed IN_WIDTH-bit lanes.
  //! The per-group layout for each pair (2 mapped symbols) is: mapped_a, interp, mapped_b
  // threshold for interpolation error (unsigned magnitude compare). Tune as required.
  // Map a signed IN_WIDTH value to a 2-bit code according to the QAM16 amplitude levels:
  // -3 -> 0, -1 -> 1, 1 -> 2, 3 -> 3. Values in-between map to the nearest level.
  // extreme negative (safety) -> -3 code
  // negative: if <= -2 -> -3 else -1
  // zero is closer to +1 than -1 in typical slicer; map to +1
  // positive: if >= 2 -> +3 else +1
  // combinational implementation
  logic [BITS_W-1:0] bits_w;
  logic error_w;
  // temporaries reused inside the loop
  logic signed [IN_WIDTH-1:0] tmp_mappedA;
  logic signed [IN_WIDTH-1:0] tmp_mappedB;
  logic signed [IN_WIDTH-1:0] tmp_interpI;
  logic signed [IN_WIDTH-1:0] tmp_mappedA_q;
  logic signed [IN_WIDTH-1:0] tmp_mappedB_q;
  logic signed [IN_WIDTH-1:0] tmp_interpQ;
  logic signed [IN_WIDTH + 1-1:0] tmp_sum_i;
  logic signed [IN_WIDTH + 1-1:0] tmp_expected_i;
  logic signed [IN_WIDTH + 1-1:0] tmp_sum_q;
  logic signed [IN_WIDTH + 1-1:0] tmp_expected_q;
  logic signed [IN_WIDTH + 1-1:0] tmp_diff_i;
  logic signed [IN_WIDTH + 1-1:0] tmp_abs_i;
  logic signed [IN_WIDTH + 1-1:0] tmp_diff_q;
  logic signed [IN_WIDTH + 1-1:0] tmp_abs_q;
  logic [OUT_WIDTH-1:0] tmp_symA;
  logic [OUT_WIDTH-1:0] tmp_symB;
  // initialize outputs
  // iterate over groups: each group covers two mapped symbols and one interpolated sample
  // compute offsets (packed little-endian lane order: lane 0 at LSB)
  // compute expected interpolated values (use signed width IN_WIDTH+1)
  // form symbols for mapped A and B: bits[3:2]=I_code, bits[1:0]=Q_code
  // place into bits_w at the correct chunk (lane 0 -> lowest OUT_WIDTH bits)
  // drive outputs
  assign bits = bits_w;
  assign error_flag = error_w;
  always_comb begin
    bits_w = 0;
    error_w = 1'b0;
    for (int g = 0; g <= N / 2 - 1; g++) begin
      tmp_mappedA = $signed(I[g * 3 * IN_WIDTH +: IN_WIDTH]);
      tmp_mappedB = $signed(I[(g * 3 + 2) * IN_WIDTH +: IN_WIDTH]);
      tmp_interpI = $signed(I[(g * 3 + 1) * IN_WIDTH +: IN_WIDTH]);
      tmp_mappedA_q = $signed(Q[g * 3 * IN_WIDTH +: IN_WIDTH]);
      tmp_mappedB_q = $signed(Q[(g * 3 + 2) * IN_WIDTH +: IN_WIDTH]);
      tmp_interpQ = $signed(Q[(g * 3 + 1) * IN_WIDTH +: IN_WIDTH]);
      tmp_sum_i = (IN_WIDTH + 1)'($signed({{(IN_WIDTH + 1-$bits(tmp_mappedA)){tmp_mappedA[$bits(tmp_mappedA)-1]}}, tmp_mappedA}) + $signed({{(IN_WIDTH + 1-$bits(tmp_mappedB)){tmp_mappedB[$bits(tmp_mappedB)-1]}}, tmp_mappedB}));
      tmp_expected_i = tmp_sum_i >>> 1;
      tmp_sum_q = (IN_WIDTH + 1)'($signed({{(IN_WIDTH + 1-$bits(tmp_mappedA_q)){tmp_mappedA_q[$bits(tmp_mappedA_q)-1]}}, tmp_mappedA_q}) + $signed({{(IN_WIDTH + 1-$bits(tmp_mappedB_q)){tmp_mappedB_q[$bits(tmp_mappedB_q)-1]}}, tmp_mappedB_q}));
      tmp_expected_q = tmp_sum_q >>> 1;
      tmp_diff_i = ((IN_WIDTH + 1 > $bits(tmp_expected_i) ? IN_WIDTH + 1 : $bits(tmp_expected_i)))'($signed({{(IN_WIDTH + 1-$bits(tmp_interpI)){tmp_interpI[$bits(tmp_interpI)-1]}}, tmp_interpI}) - tmp_expected_i);
      tmp_abs_i = tmp_diff_i < 0 ? -tmp_diff_i : tmp_diff_i;
      tmp_diff_q = ((IN_WIDTH + 1 > $bits(tmp_expected_q) ? IN_WIDTH + 1 : $bits(tmp_expected_q)))'($signed({{(IN_WIDTH + 1-$bits(tmp_interpQ)){tmp_interpQ[$bits(tmp_interpQ)-1]}}, tmp_interpQ}) - tmp_expected_q);
      tmp_abs_q = tmp_diff_q < 0 ? -tmp_diff_q : tmp_diff_q;
      if ($unsigned(tmp_abs_i) > (IN_WIDTH + 1)'($unsigned(ERROR_THRESHOLD)) || $unsigned(tmp_abs_q) > (IN_WIDTH + 1)'($unsigned(ERROR_THRESHOLD))) begin
        error_w = 1'b1;
      end
      tmp_symA = $unsigned(map_level(tmp_mappedA)) << 2 | OUT_WIDTH'($unsigned(map_level(tmp_mappedA_q)));
      tmp_symB = $unsigned(map_level(tmp_mappedB)) << 2 | OUT_WIDTH'($unsigned(map_level(tmp_mappedB_q)));
      bits_w = bits_w | BITS_W'($unsigned(tmp_symA)) << g * 2 * OUT_WIDTH;
      bits_w = bits_w | BITS_W'($unsigned(tmp_symB)) << (g * 2 + 1) * OUT_WIDTH;
    end
  end

endmodule

