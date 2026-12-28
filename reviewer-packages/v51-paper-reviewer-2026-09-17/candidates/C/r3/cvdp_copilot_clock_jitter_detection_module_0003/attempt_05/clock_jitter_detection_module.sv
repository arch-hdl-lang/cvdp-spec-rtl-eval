module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5,
  localparam int COUNT_W = 16,
  localparam int ALLOW_MIN_C = JITTER_THRESHOLD > 1 ? JITTER_THRESHOLD - 1 : 0,
  localparam int ALLOW_MAX_C = JITTER_THRESHOLD + 1
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  logic [31:0] measured32;
  // single-cycle pulse output when jitter is detected (1-cycle registered output)
  // counter width: 16 bits (sufficient for typical inter-edge counts)
  // internal registers
  logic prev_system_clk;
  logic [COUNT_W-1:0] edge_count;
  logic last_edge_valid;
  // precompute allowable bounds (const-int arithmetic)
  // measured inter-edge distance (widened) = stored counter + 1
  assign measured32 = (32 > 1 ? 32 : 1)'(32'($unsigned(edge_count)) + 1);
  // Single synchronous process to ensure deterministic latency
  always_ff @(posedge clk) begin
    if (rst) begin
      jitter_detected <= 0;
    end else begin
      if (rst) begin
        jitter_detected <= 1'b0;
      end else begin
        // detect rising edge of system_clk sampled by clk domain
        // Default: no jitter this cycle
        jitter_detected <= 1'b0;
        if (!prev_system_clk && system_clk) begin
          if (last_edge_valid) begin
            // A complete interval (edge_count) has just finished. The stored
            // edge_count holds the number of clk cycles that elapsed since the
            // previous sampled rising edge excluding the current sample cycle.
            // To measure the full inter-edge distance as seen by the primary
            // clock, add one and compare the widened value against the allowed
            // window. This adjustment fixes an off-by-one that caused missed
            // detection pulses in the previous attempt.
            if (measured32 < ALLOW_MIN_C || measured32 > ALLOW_MAX_C) begin
              jitter_detected <= 1'b1;
            end
          end
        end
      end
      // (no persistent history required by the public contract)
      // first observed rising edge: establish baseline, next interval is
      // the first eligible one for checking
      // reset counter to begin measuring next interval
      // no sampled rising edge: continue counting
      // update sampled previous system clock for next cycle
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      prev_system_clk <= 1'b0;
      edge_count <= 0;
      last_edge_valid <= 1'b0;
    end else begin
      if (!prev_system_clk && system_clk) begin
        if (last_edge_valid) begin
        end else begin
          last_edge_valid <= 1'b1;
        end
        edge_count <= 0;
      end else begin
        edge_count <= (COUNT_W > 1 ? COUNT_W : 1)'(edge_count + 1);
      end
      prev_system_clk <= system_clk;
    end
  end

endmodule

