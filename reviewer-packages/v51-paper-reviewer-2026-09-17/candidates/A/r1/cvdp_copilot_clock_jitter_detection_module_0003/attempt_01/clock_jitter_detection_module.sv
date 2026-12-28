//! ---
//! spec_md: doc/specs/clock_jitter_detection_module.md
//! tags: [clocking, jitter, edge-detect]
//! refs:
//!   - "Specification: detect clock jitter by measuring cycles between system_clk rising edges"
//! ---
//!
//! Detect clock jitter by counting primary clock cycles between rising edges of system_clk.
/// Clock jitter detection module.
///
/// Measures number of `clk` cycles between consecutive sampled rising edges of `system_clk`.
/// Asserts `jitter_detected` for one `clk` cycle when the measured interval differs from
/// the configured JITTER_THRESHOLD by more than one cycle. Reset is synchronous.
module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  logic [31:0] THR32;
  // Internal state
  logic prev_system_clk;
  // sampled previous value of system_clk
  logic [31:0] edge_count;
  // cycles counted since last observed rising edge
  logic [31:0] edge_count_r;
  // previous measured interval (for observability)
  logic have_started;
  // true after the first valid starting edge
  // typed constant for safe width math
  assign THR32 = JITTER_THRESHOLD;
  // Default to use the module clock for sequential blocks
  always_ff @(posedge clk) begin
    if (rst) begin
      // synchronous reset clears history and outputs
      prev_system_clk <= 1'b0;
      edge_count <= 0;
      edge_count_r <= 0;
      have_started <= 1'b0;
      jitter_detected <= 1'b0;
    end else begin
      if (!prev_system_clk && system_clk) begin
        // a completed interval is available in edge_count
        if (have_started) begin
          // compare measured interval to threshold; accept +/-1, flag if deviation > 1
          if (edge_count > (32 > 1 ? 32 : 1)'(THR32 + 1)) begin
            jitter_detected <= 1'b1;
          end else if ((32 > 1 ? 32 : 1)'(edge_count + 1) < THR32) begin
            jitter_detected <= 1'b1;
          end else begin
            jitter_detected <= 1'b0;
          end
        end else begin
          // first observed rising edge establishes baseline, no detection this time
          jitter_detected <= 1'b0;
          have_started <= 1'b1;
        end
        // record measured interval and restart counting for the next interval
        edge_count_r <= edge_count;
        edge_count <= 0;
      end else begin
        // not an observed system_clk rising edge: increment cycle counter (wrapping arithmetic)
        edge_count <= (32 > 1 ? 32 : 1)'(edge_count + 1);
        // ensure output is low between detections
        jitter_detected <= 1'b0;
      end
      // always update sampled previous value at the clock edge
      prev_system_clk <= system_clk;
    end
  end

endmodule

