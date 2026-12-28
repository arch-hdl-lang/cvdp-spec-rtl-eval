module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  parameter [IN_WIDTH + 1-1:0] ERROR_THRESHOLD = 1,
  localparam int SEGMENTS = N + N / 2,
  localparam int IN_TOTAL_BITS = SEGMENTS * IN_WIDTH,
  localparam int OUT_TOTAL_BITS = N * OUT_WIDTH
) (
  input logic [IN_TOTAL_BITS-1:0] I,
  input logic [IN_TOTAL_BITS-1:0] Q,
  output logic [OUT_TOTAL_BITS-1:0] bits,
  output logic error_flag
);

  function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] val);
    if (val == -3) begin
      map_level = 2'd0;
    end else if (val == -1) begin
      map_level = 2'd1;
    end else begin
      if (val == 1) begin
        map_level = 2'd2;
      end else begin
        map_level = 2'd3;
      end
    end
  endfunction
  
  function automatic logic interp_error(input logic signed [IN_WIDTH-1:0] m0, input logic signed [IN_WIDTH-1:0] m1, input logic signed [IN_WIDTH-1:0] interp);
    logic signed [IN_WIDTH + 1-1:0] expected;
    logic signed [IN_WIDTH + 1-1:0] diff;
    logic [IN_WIDTH + 1-1:0] absd;
    logic [IN_WIDTH + 1-1:0] thr;
    expected = (m0 + m1) / 2;
    diff = $signed({{(IN_WIDTH + 1-IN_WIDTH){interp[IN_WIDTH-1]}}, interp}) - expected;
    absd = diff < 0 ? $unsigned(-diff) : $unsigned(diff);
    thr = ERROR_THRESHOLD;
    interp_error = absd > thr;
  endfunction
  
  // Parameters
  // even and >=2
  // fixed at 4 by contract
  // fixed at 3 by contract
  // allowable deviation before flag
  // Derived sizes
  // segments = mapped + interpolated
  // Ports: combinational, packed vectors
  // packed signed segments (MSB-first segment 0)
  // helper: map a signed IN_WIDTH value to 2-bit code per constellation
  // -3 -> 00, -1 -> 01, 1 -> 10, 3 -> 11
  // any other value defaults to highest level encoding (3 -> 11)
  // helper: check whether interpolated sample deviates beyond threshold
  // Combinational logic: extract segments, demap, check interpolated errors
  always_comb begin
    // initialize outputs
    bits = 0;
    error_flag = 1'b0;
    // Total segments and bit indexing: segment k occupies bits [ (SEGMENTS-1-k)*IN_WIDTH +: IN_WIDTH ]
    for (int g = 0; g <= N / 2 - 1; g++) begin
      // compute part-select starts inline
      // mapped0 start
      bits[((N - 1) - 2 * g) * OUT_WIDTH +: OUT_WIDTH] = {map_level($signed(I[((SEGMENTS - 1) - g * 3) * IN_WIDTH +: IN_WIDTH])), map_level($signed(Q[((SEGMENTS - 1) - g * 3) * IN_WIDTH +: IN_WIDTH]))};
      // mapped1 start
      bits[((N - 1) - (2 * g + 1)) * OUT_WIDTH +: OUT_WIDTH] = {map_level($signed(I[((SEGMENTS - 1) - (g * 3 + 2)) * IN_WIDTH +: IN_WIDTH])), map_level($signed(Q[((SEGMENTS - 1) - (g * 3 + 2)) * IN_WIDTH +: IN_WIDTH]))};
      // interpolated comparison (I)
      if (interp_error($signed(I[((SEGMENTS - 1) - g * 3) * IN_WIDTH +: IN_WIDTH]), $signed(I[((SEGMENTS - 1) - (g * 3 + 2)) * IN_WIDTH +: IN_WIDTH]), $signed(I[((SEGMENTS - 1) - (g * 3 + 1)) * IN_WIDTH +: IN_WIDTH]))) begin
        error_flag = 1'b1;
      end
      // interpolated comparison (Q)
      if (interp_error($signed(Q[((SEGMENTS - 1) - g * 3) * IN_WIDTH +: IN_WIDTH]), $signed(Q[((SEGMENTS - 1) - (g * 3 + 2)) * IN_WIDTH +: IN_WIDTH]), $signed(Q[((SEGMENTS - 1) - (g * 3 + 1)) * IN_WIDTH +: IN_WIDTH]))) begin
        error_flag = 1'b1;
      end
    end
  end

endmodule

