//! ---
//! spec_md: doc/specs/qam16_demapper_interpolated.md
//! tags: [qam16, demapper, interpolated, error-detect]
//! ---
//!
//! Combinational QAM16 demapper that decodes packed signed I/Q inputs and
//! detects errors in interpolated samples by comparing them to the average of
//! their neighboring mapped samples. Emits N 4-bit symbols and a single
//! error_flag when any interpolated deviation exceeds ERROR_THRESHOLD.
/// QAM16 demapper (combinational).
///
/// Decodes packed I/Q samples (signed IN_WIDTH-bit segments) into N OUT_WIDTH-bit
/// symbols and raises an error flag when interpolated samples differ from the
/// average of their surrounding mapped samples by more than a threshold.
module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  localparam int ERROR_THRESHOLD = 1,
  localparam int TOTAL_SAMPLES = N + N / 2
) (
  input logic [TOTAL_SAMPLES * IN_WIDTH-1:0] I,
  input logic [TOTAL_SAMPLES * IN_WIDTH-1:0] Q,
  output logic [N * OUT_WIDTH-1:0] bits,
  output logic error_flag
);

  function automatic logic [1:0] iq_level_to_2b(input logic signed [IN_WIDTH-1:0] val);
    if (val == -3) begin
      iq_level_to_2b = 'b0;
    end else if (val == -1) begin
      iq_level_to_2b = 'b1;
    end else begin
      if (val == 1) begin
        iq_level_to_2b = 'b10;
      end else begin
        iq_level_to_2b = 'b11;
      end
    end
  endfunction
  
  function automatic logic interp_error(input logic signed [IN_WIDTH-1:0] left, input logic signed [IN_WIDTH-1:0] right, input logic signed [IN_WIDTH-1:0] interp);
    logic signed [IN_WIDTH + 1-1:0] left_ext;
    logic signed [IN_WIDTH + 1-1:0] right_ext;
    logic signed [IN_WIDTH + 1-1:0] expected;
    logic signed [IN_WIDTH + 1-1:0] interp_ext;
    logic signed [IN_WIDTH + 1-1:0] diff;
    logic [IN_WIDTH + 1-1:0] absd;
    logic [IN_WIDTH + 1-1:0] thr;
    left_ext = $signed({{(IN_WIDTH + 1-IN_WIDTH){left[IN_WIDTH-1]}}, left});
    right_ext = $signed({{(IN_WIDTH + 1-IN_WIDTH){right[IN_WIDTH-1]}}, right});
    expected = (left_ext + right_ext) / 2;
    interp_ext = $signed({{(IN_WIDTH + 1-IN_WIDTH){interp[IN_WIDTH-1]}}, interp});
    diff = interp_ext - expected;
    absd = diff < 0 ? $unsigned(-diff) : $unsigned(diff);
    thr = (IN_WIDTH + 1)'(ERROR_THRESHOLD);
    interp_error = absd > thr;
  endfunction
  
  // ERROR_THRESHOLD operates on absolute deviation in the same signed range
  // extended to IN_WIDTH+1 bits. Default 1 (tunable by evaluator if desired).
  // Total number of 3/2*N entries (mapped, interp, mapped repeating). N is even.
  // helper: check whether interp differs from average(left,right) by > threshold
  // wires / temps
  logic signed [TOTAL_SAMPLES-1:0] [IN_WIDTH-1:0] i_samples;
  logic signed [TOTAL_SAMPLES-1:0] [IN_WIDTH-1:0] q_samples;
  logic [N-1:0] [OUT_WIDTH-1:0] decoded_words;
  logic [TOTAL_SAMPLES-1:0] is_mapped;
  logic [N * OUT_WIDTH-1:0] cat;
  logic any_error;
  always_comb begin
    // fill i_samples and q_samples by slicing packed inputs MSB..LSB using variable part-select
    for (int idx = 0; idx <= TOTAL_SAMPLES - 1; idx++) begin
      i_samples[idx] = $signed($signed(I[(TOTAL_SAMPLES * IN_WIDTH - 1) - idx * IN_WIDTH -: IN_WIDTH]));
      q_samples[idx] = $signed($signed(Q[(TOTAL_SAMPLES * IN_WIDTH - 1) - idx * IN_WIDTH -: IN_WIDTH]));
    end
    // mark mapped positions and decode per pair
    // For pair p in 0..(N/2-1): positions are [mapped_left = 3*p, interp = 3*p+1, mapped_right = 3*p+2]
    for (int s = 0; s <= TOTAL_SAMPLES - 1; s++) begin
      is_mapped[s] = 1'b0;
    end
    for (int p = 0; p <= N / 2 - 1; p++) begin
      is_mapped[3 * p] = 1'b1;
      is_mapped[3 * p + 2] = 1'b1;
      // decode left mapped symbol -> placed at decoded_words[2*p]
      decoded_words[2 * p] = {iq_level_to_2b($signed(i_samples[3 * p])), iq_level_to_2b($signed(q_samples[3 * p]))};
      // decode right mapped symbol -> decoded_words[2*p+1]
      decoded_words[2 * p + 1] = {iq_level_to_2b($signed(i_samples[3 * p + 2])), iq_level_to_2b($signed(q_samples[3 * p + 2]))};
    end
    // assemble bits packed MSB-first: decoded_words[0] at top
    cat = 0;
    for (int k = 0; k <= N - 1; k++) begin
      cat[((N - 1) - k) * OUT_WIDTH +: OUT_WIDTH] = decoded_words[k];
    end
    bits = cat;
    // error detection over all interp positions
    any_error = 1'b0;
    for (int p = 0; p <= N / 2 - 1; p++) begin
      if (interp_error($signed(i_samples[3 * p]), $signed(i_samples[3 * p + 2]), $signed(i_samples[3 * p + 1]))) begin
        any_error = 1'b1;
      end
      if (interp_error($signed(q_samples[3 * p]), $signed(q_samples[3 * p + 2]), $signed(q_samples[3 * p + 1]))) begin
        any_error = 1'b1;
      end
    end
    error_flag = any_error;
  end

endmodule

