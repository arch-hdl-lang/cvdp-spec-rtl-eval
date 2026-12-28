// QAM16 demapper with interpolated error detection
// Top-level: qam16_demapper_interpolated
module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4, // fixed at 4 per spec
  parameter int IN_WIDTH = 3    // fixed at 3 per spec
) (
  input  logic signed [( (N + (N/2)) * IN_WIDTH )-1:0] I,
  input  logic signed [( (N + (N/2)) * IN_WIDTH )-1:0] Q,
  output logic [N*OUT_WIDTH-1:0] bits,
  output logic error_flag
);

  // Local parameters
  localparam int TOTAL_SAMPLES = N + (N/2); // N mapped + N/2 interpolated
  localparam int PAIR_COUNT = N/2; // number of mapped-pairs (each pair has an interpolated sample)
  localparam int SUM_WIDTH = IN_WIDTH + 1; // to hold sum of two IN_WIDTH signed values
  // threshold for allowed deviation (width-matched)
  localparam logic [SUM_WIDTH-1:0] ERROR_THRESHOLD = 'd1;

  // Arrays for samples (LSB-first packing assumed)
  logic signed [IN_WIDTH-1:0] samples_i [0:TOTAL_SAMPLES-1];
  logic signed [IN_WIDTH-1:0] samples_q [0:TOTAL_SAMPLES-1];

  // temporaries (module scope for broader tool compatibility)
  logic signed [IN_WIDTH-1:0] tmp_m0_i, tmp_m1_i, tmp_interp_i;
  logic signed [IN_WIDTH-1:0] tmp_m0_q, tmp_m1_q, tmp_interp_q;
  logic signed [SUM_WIDTH-1:0] tmp_sum_i, tmp_expected_i, tmp_sum_q, tmp_expected_q;
  logic signed [SUM_WIDTH-1:0] tmp_diff_i, tmp_diff_q;
  logic [SUM_WIDTH-1:0] tmp_absdiff_i, tmp_absdiff_q;
  logic [1:0] tmp_i_bits0, tmp_q_bits0, tmp_i_bits1, tmp_q_bits1;
  // index temporaries at module scope
  integer tmp_pos_int;
  integer tmp_out_idx0_int;
  integer tmp_out_idx1_int;

  // Unpack inputs into arrays
  genvar gi;
  generate
    for (gi = 0; gi < TOTAL_SAMPLES; gi = gi + 1) begin : UNPACK
      // take IN_WIDTH bits per sample, starting at LSB
      assign samples_i[gi] = I[gi*IN_WIDTH +: IN_WIDTH];
      assign samples_q[gi] = Q[gi*IN_WIDTH +: IN_WIDTH];
    end
  endgenerate

  // helper: map signed level to 2-bit code
  function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] v);
    begin
      // Map -3,-1,1,3 to 00,01,10,11 respectively
      if ($signed(v) == -3)      map_level = 2'b00;
      else if ($signed(v) == -1) map_level = 2'b01;
      else if ($signed(v) ==  1) map_level = 2'b10;
      else if ($signed(v) ==  3) map_level = 2'b11;
      else begin
        // If an unexpected value appears, saturate to nearest mapping
        if ($signed(v) < 0) begin
          // either -4 or -2 -> choose -3 mapping
          map_level = 2'b00;
        end else begin
          // 0 or 2 -> choose 1 mapping
          map_level = 2'b10;
        end
      end
    end
  endfunction

  // helper: absolute value for signed vector of width SUM_WIDTH
  function automatic logic [SUM_WIDTH-1:0] abs_sum(input logic signed [SUM_WIDTH-1:0] x);
    logic signed [SUM_WIDTH-1:0] tmp;
    begin
      tmp = x;
      if (tmp < 0) abs_sum = -tmp; else abs_sum = tmp;
    end
  endfunction

  // Combinational processing: demap and error checking
  integer i_idx;
  always_comb begin
    error_flag = 1'b0;
    // default bits to zero
    bits = '0;
    // Use module-scope temporaries

    // For each pair of mapped symbols: samples at positions [3*b], [3*b+1]=interp, [3*b+2]
    for (i_idx = 0; i_idx < PAIR_COUNT; i_idx = i_idx + 1) begin
      tmp_pos_int = 3*i_idx;
      // mapped indices in output
      tmp_out_idx0_int = 2*i_idx;
      tmp_out_idx1_int = 2*i_idx + 1;

      // Extract mapped and interpolated samples (I and Q)
      tmp_m0_i    = samples_i[tmp_pos_int];
      tmp_m1_i    = samples_i[tmp_pos_int+2];
      tmp_interp_i= samples_i[tmp_pos_int+1];

      tmp_m0_q    = samples_q[tmp_pos_int];
      tmp_m1_q    = samples_q[tmp_pos_int+2];
      tmp_interp_q= samples_q[tmp_pos_int+1];

      // compute expected interpolated values: (m0 + m1) / 2 using SUM_WIDTH

      tmp_sum_i = $signed(tmp_m0_i) + $signed(tmp_m1_i);
      tmp_expected_i = tmp_sum_i >>> 1; // arithmetic divide by 2

      tmp_sum_q = $signed(tmp_m0_q) + $signed(tmp_m1_q);
      tmp_expected_q = tmp_sum_q >>> 1;

      // difference between actual interpolated (sign-extended) and expected
      tmp_diff_i = $signed({{1{tmp_interp_i[IN_WIDTH-1]}}, tmp_interp_i}) - tmp_expected_i;
      tmp_diff_q = $signed({{1{tmp_interp_q[IN_WIDTH-1]}}, tmp_interp_q}) - tmp_expected_q;

      tmp_absdiff_i = abs_sum(tmp_diff_i);
      tmp_absdiff_q = abs_sum(tmp_diff_q);

      if (tmp_absdiff_i > ERROR_THRESHOLD || tmp_absdiff_q > ERROR_THRESHOLD) begin
        error_flag = 1'b1;
      end

      // map the two mapped samples to 2+2 bits each
      tmp_i_bits0 = map_level(tmp_m0_i);
      tmp_q_bits0 = map_level(tmp_m0_q);
      tmp_i_bits1 = map_level(tmp_m1_i);
      tmp_q_bits1 = map_level(tmp_m1_q);

      // pack into bits vector: each mapped symbol is OUT_WIDTH bits = {I[1:0], Q[1:0]}
      bits[tmp_out_idx0_int*OUT_WIDTH +: OUT_WIDTH] = {tmp_i_bits0, tmp_q_bits0};
      bits[tmp_out_idx1_int*OUT_WIDTH +: OUT_WIDTH] = {tmp_i_bits1, tmp_q_bits1};
    end
  end

endmodule
