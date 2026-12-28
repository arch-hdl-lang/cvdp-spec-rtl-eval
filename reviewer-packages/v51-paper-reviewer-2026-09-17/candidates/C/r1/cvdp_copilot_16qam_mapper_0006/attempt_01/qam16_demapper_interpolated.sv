module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  parameter int ERROR_THRESHOLD = 1,
  localparam int SAMPLES = N + N / 2,
  localparam int TOTAL_BITS = SAMPLES * IN_WIDTH,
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
  // Packed input vectors as element vectors (each element is a signed IN_WIDTH)
  // concatenated 4-bit symbols: {Ibits, Qbits}
  // local computed sizes
  // total packed segments
  // each group holds 2 mapped + 1 interp
  // resized threshold for comparisons
  assign thr = (IN_WIDTH + 1)'(ERROR_THRESHOLD);
  // Helper: map a 3-bit signed level (-3,-1,1,3) to 2-bit code
  // default mapping for out-of-spec levels: nearest/clamped style
  // a mutable wire used as an accumulator across the procedural comb loop
  logic any_error;
  // per-group absolute-difference vectors to simplify combinational logic
  logic [GROUPS-1:0] [IN_WIDTH + 1-1:0] abs_diff_i_vec;
  logic [GROUPS-1:0] [IN_WIDTH + 1-1:0] abs_diff_q_vec;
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
      logic [IN_WIDTH-1:0] arch_idx_base_6;
      logic [IN_WIDTH-1:0] arch_idx_base_7;
      logic [IN_WIDTH-1:0] arch_idx_base_8;
      logic [IN_WIDTH-1:0] arch_idx_base_9;
      logic [IN_WIDTH-1:0] arch_idx_base_10;
      logic [IN_WIDTH-1:0] arch_idx_base_11;
      logic [IN_WIDTH-1:0] arch_idx_base_12;
      logic [IN_WIDTH-1:0] arch_idx_base_13;
      logic [IN_WIDTH-1:0] arch_idx_base_14;
      logic [IN_WIDTH-1:0] arch_idx_base_15;
      logic [IN_WIDTH-1:0] arch_idx_base_16;
      logic [IN_WIDTH-1:0] arch_idx_base_17;
      // I-side
      arch_idx_base_0 = I[g * 3 + 2];
      arch_idx_base_1 = I[g * 3 + 1];
      arch_idx_base_2 = I[g * 3 + 3];
      if ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_0[IN_WIDTH-1]}}, arch_idx_base_0}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_1[IN_WIDTH-1]}}, arch_idx_base_1}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_2[IN_WIDTH-1]}}, arch_idx_base_2})) / 2 < 0) begin
        arch_idx_base_3 = I[g * 3 + 2];
        arch_idx_base_4 = I[g * 3 + 1];
        arch_idx_base_5 = I[g * 3 + 3];
        abs_diff_i_vec[g] = (IN_WIDTH + 1)'($unsigned(-($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_3[IN_WIDTH-1]}}, arch_idx_base_3}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_4[IN_WIDTH-1]}}, arch_idx_base_4}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_5[IN_WIDTH-1]}}, arch_idx_base_5})) / 2)));
      end else begin
        arch_idx_base_6 = I[g * 3 + 2];
        arch_idx_base_7 = I[g * 3 + 1];
        arch_idx_base_8 = I[g * 3 + 3];
        abs_diff_i_vec[g] = (IN_WIDTH + 1)'($unsigned($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_6[IN_WIDTH-1]}}, arch_idx_base_6}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_7[IN_WIDTH-1]}}, arch_idx_base_7}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_8[IN_WIDTH-1]}}, arch_idx_base_8})) / 2));
      end
      // Q-side
      arch_idx_base_9 = Q[g * 3 + 2];
      arch_idx_base_10 = Q[g * 3 + 1];
      arch_idx_base_11 = Q[g * 3 + 3];
      if ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_9[IN_WIDTH-1]}}, arch_idx_base_9}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_10[IN_WIDTH-1]}}, arch_idx_base_10}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_11[IN_WIDTH-1]}}, arch_idx_base_11})) / 2 < 0) begin
        arch_idx_base_12 = Q[g * 3 + 2];
        arch_idx_base_13 = Q[g * 3 + 1];
        arch_idx_base_14 = Q[g * 3 + 3];
        abs_diff_q_vec[g] = (IN_WIDTH + 1)'($unsigned(-($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_12[IN_WIDTH-1]}}, arch_idx_base_12}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_13[IN_WIDTH-1]}}, arch_idx_base_13}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_14[IN_WIDTH-1]}}, arch_idx_base_14})) / 2)));
      end else begin
        arch_idx_base_15 = Q[g * 3 + 2];
        arch_idx_base_16 = Q[g * 3 + 1];
        arch_idx_base_17 = Q[g * 3 + 3];
        abs_diff_q_vec[g] = (IN_WIDTH + 1)'($unsigned($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_15[IN_WIDTH-1]}}, arch_idx_base_15}) - ($signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_16[IN_WIDTH-1]}}, arch_idx_base_16}) + $signed({{(IN_WIDTH + 1-IN_WIDTH){arch_idx_base_17[IN_WIDTH-1]}}, arch_idx_base_17})) / 2));
      end
    end
    // any error if any group's I or Q absolute diff exceeds threshold
    any_error = abs_diff_i_vec[0] > thr || abs_diff_i_vec[1] > thr || abs_diff_q_vec[0] > thr || abs_diff_q_vec[1] > thr;
    // output bits
    for (int j = 0; j <= N - 1; j++) begin
      bits[N * OUT_WIDTH - (j + 1) * OUT_WIDTH +: OUT_WIDTH] = {map_level($signed(I[(j / 2) * 3 + (j % 2) * 2])), map_level($signed(Q[(j / 2) * 3 + (j % 2) * 2]))};
    end
    error_flag = any_error;
  end

endmodule

