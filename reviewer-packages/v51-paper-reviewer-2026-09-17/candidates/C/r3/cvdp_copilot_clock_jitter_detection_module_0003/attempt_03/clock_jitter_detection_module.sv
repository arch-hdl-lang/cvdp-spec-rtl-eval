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

  // single-cycle pulse output when jitter is detected (1-cycle registered output)
  // counter width: 16 bits (sufficient for typical inter-edge counts)
  // internal registers
  logic prev_system_clk;
  logic [COUNT_W-1:0] edge_count;
  logic [COUNT_W-1:0] edge_count_r;
  logic last_edge_valid;
  // precompute allowable bounds (const-int arithmetic)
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
            // compare the stored previous interval against the allowed window
            // widen counter for comparison
            if (32'($unsigned(edge_count_r)) < ALLOW_MIN_C || 32'($unsigned(edge_count_r)) > ALLOW_MAX_C) begin
              jitter_detected <= 1'b1;
            end
          end
        end
      end
      // update stored previous interval with the newly completed one
      // first observed rising edge: establish baseline
      // reset counter to begin measuring next interval
      // no sampled rising edge: continue counting
      // update sampled previous system clock for next cycle
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      prev_system_clk <= 1'b0;
      edge_count <= 0;
      edge_count_r <= 0;
      last_edge_valid <= 1'b0;
    end else begin
      if (!prev_system_clk && system_clk) begin
        if (last_edge_valid) begin
          edge_count_r <= edge_count;
        end else begin
          edge_count_r <= edge_count;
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

