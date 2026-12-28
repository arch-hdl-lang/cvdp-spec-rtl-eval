module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  parameter int ERROR_THRESHOLD = 1,
  localparam int SAMPLES = N + N / 2,
  localparam int GROUPS = N / 2
) (
  input logic signed [SAMPLES-1:0] [IN_WIDTH-1:0] I,
  input logic signed [SAMPLES-1:0] [IN_WIDTH-1:0] Q,
  output logic [N * OUT_WIDTH-1:0] bits,
  output logic error_flag
);

  function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] v);
    if (v == -3) begin
      map_level = 2'd0;
    end else if (v == -1) begin
      map_level = 2'd1;
    end else begin
      if (v == 1) begin
        map_level = 2'd2;
      end else if (v == 3) begin
        map_level = 2'd3;
      end else begin
        map_level = 2'd0;
      end
    end
  endfunction
  
  logic [IN_WIDTH + 1-1:0] thr;
  // fixed by contract
  // fixed by contract
  // absolute diff threshold (units of input LSB)
  // local computed sizes (must be declared before ports that use them)
  // total packed segments
  // local param TOTAL_BITS removed (unused) to avoid lint warnings
  // each group holds 2 mapped + 1 interp
  // Packed input vectors as element vectors (each element is a signed IN_WIDTH)
  // concatenated 4-bit symbols: {Ibits, Qbits}
  // resized threshold for comparisons
  assign thr = (IN_WIDTH + 1)'(ERROR_THRESHOLD);
  // Helper: map a 3-bit signed level (-3,-1,1,3) to 2-bit code
  // default mapping for out-of-spec levels: nearest/clamped style
  logic any_error;
  // per-group absolute-difference vectors to simplify combinational logic
  logic [GROUPS-1:0] [IN_WIDTH + 1-1:0] abs_diff_i_vec;
  logic [GROUPS-1:0] [IN_WIDTH + 1-1:0] abs_diff_q_vec;
  // temporary extended and intermediate vectors for comb arithmetic
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] i_left_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] i_interp_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] i_right_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] q_left_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] q_interp_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] q_right_ext_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] i_avg_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] q_avg_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] i_diff_vec;
  logic signed [GROUPS-1:0] [IN_WIDTH + 1-1:0] q_diff_vec;
  // single comb block: compute per-group diffs, global error, and output bits
  always_comb begin
    // initialize defaults to avoid inferred latches
    abs_diff_i_vec = 0;
    abs_diff_q_vec = 0;
    bits = 0;
    // loop and assign per-element
    for (int g = 0; g <= GROUPS - 1; g++) begin
      logic [IN_WIDTH-1:0] arch_idx_base_0;
      logic [IN_WIDTH-1:0] arch_idx_base_1;
      logic [IN_WIDTH-1:0] arch_idx_base_2;
      logic [IN_WIDTH-1:0] arch_idx_base_3;
      logic [IN_WIDTH-1:0] arch_idx_base_4;
      logic [IN_WIDTH-1:0] arch_idx_base_5;
      // indices per group: [mapped_left, interpolated, mapped_right] => offsets 0,1,2
      arch_idx_base_0 = I[g * 3 + 0];
      i_left_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_0[IN_WIDTH-1]}}, arch_idx_base_0});
      arch_idx_base_1 = I[g * 3 + 1];
      i_interp_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_1[IN_WIDTH-1]}}, arch_idx_base_1});
      arch_idx_base_2 = I[g * 3 + 2];
      i_right_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_2[IN_WIDTH-1]}}, arch_idx_base_2});
      i_avg_vec[g] = ($signed(i_left_ext_vec[g]) + $signed(i_right_ext_vec[g])) / 2;
      i_diff_vec[g] = $signed(i_interp_ext_vec[g]) - $signed(i_avg_vec[g]);
      if ($signed(i_diff_vec[g]) < 0) begin
        abs_diff_i_vec[g] = (IN_WIDTH + 1)'($unsigned(-$signed(i_diff_vec[g])));
      end else begin
        abs_diff_i_vec[g] = (IN_WIDTH + 1)'($unsigned($signed(i_diff_vec[g])));
      end
      // Q-side
      arch_idx_base_3 = Q[g * 3 + 0];
      q_left_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_3[IN_WIDTH-1]}}, arch_idx_base_3});
      arch_idx_base_4 = Q[g * 3 + 1];
      q_interp_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_4[IN_WIDTH-1]}}, arch_idx_base_4});
      arch_idx_base_5 = Q[g * 3 + 2];
      q_right_ext_vec[g] = $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_5[IN_WIDTH-1]}}, arch_idx_base_5});
      q_avg_vec[g] = ($signed(q_left_ext_vec[g]) + $signed(q_right_ext_vec[g])) / 2;
      q_diff_vec[g] = $signed(q_interp_ext_vec[g]) - $signed(q_avg_vec[g]);
      if ($signed(q_diff_vec[g]) < 0) begin
        abs_diff_q_vec[g] = (IN_WIDTH + 1)'($unsigned(-$signed(q_diff_vec[g])));
      end else begin
        abs_diff_q_vec[g] = (IN_WIDTH + 1)'($unsigned($signed(q_diff_vec[g])));
      end
    end
    // any error if any group's I or Q absolute diff exceeds threshold
    any_error = 1'b0;
    for (int g = 0; g <= GROUPS - 1; g++) begin
      if (abs_diff_i_vec[g] > thr || abs_diff_q_vec[g] > thr) begin
        any_error = 1'b1;
      end
    end
    // output bits
    for (int j = 0; j <= N - 1; j++) begin
      // mapped symbol index: for pair (mapped_left, interp, mapped_right) use mapped positions 0 and 2
      // place symbol j at the natural increasing index (LSB-side) to match expected bit ordering
      bits[j * OUT_WIDTH +: OUT_WIDTH] = {map_level($signed(I[(j / 2) * 3 + (j % 2) * 2])), map_level($signed(Q[(j / 2) * 3 + (j % 2) * 2]))};
    end
    error_flag = any_error;
  end

endmodule

