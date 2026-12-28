//! ---
//! spec_md: doc/specs/clock_jitter_detection_module.md
//! tags: [clock, jitter, detection]
//! ---
//!
//! Clock jitter detection module: measures clk cycles between sampled rising
//! edges of system_clk. Asserts jitter_detected for one clk cycle when the
//! measured interval differs from JITTER_THRESHOLD by more than one cycle.
/// Clock jitter detection module.
///
/// Counts primary `clk` cycles between rising edges of `system_clk` and
/// asserts a one-cycle pulse when the interval deviates from the
/// parameterized JITTER_THRESHOLD by more than one.
module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  logic sys_rising;
  logic [15:0] thr;
  logic [15:0] diff;
  // synchronous, active-high
  // Internal state (reset handled in seq to allow sampling system_clk during reset)
  logic prev_system_clk;
  // sampled previous system_clk for edge detection
  logic [15:0] edge_count;
  // counts clk cycles since last detected system_clk rising
  logic [15:0] edge_count_r;
  // previous measured interval (for recording)
  logic have_prev;
  // true after first complete interval observed
  // combinational helpers
  assign sys_rising = prev_system_clk == 1'b0 && system_clk == 1'b1;
  assign thr = 16'(JITTER_THRESHOLD);
  // absolute difference between stored previous interval (edge_count_r) and threshold
  assign diff = edge_count_r >= thr ? 16'(edge_count_r - thr) : 16'(thr - edge_count_r);
  // single synchronous process: update sampling, counters, and detection in one clocked block
  always_ff @(posedge clk) begin
    // synchronous reset: initialize counters and sample-aligned prev_system_clk to avoid spurious startup edge
    if (rst) begin
      edge_count <= 0;
      edge_count_r <= 0;
      have_prev <= 1'b0;
      jitter_detected <= 1'b0;
      prev_system_clk <= system_clk;
    end else begin
      // detect rising edge using previously-sampled prev_system_clk
      if (sys_rising) begin
        // when a rising edge is observed, compare the previous recorded interval
        if (have_prev) begin
          // compute difference and flag jitter when distance from threshold > 1
          if (diff > 1) begin
            jitter_detected <= 1'b1;
          end else begin
            jitter_detected <= 1'b0;
          end
        end else begin
          // first observed interval; establish baseline but do not assert
          jitter_detected <= 1'b0;
        end
        // record the completed interval into edge_count_r (count + 1) and restart counting
        edge_count_r <= (16 > 1 ? 16 : 1)'(edge_count + 1);
        edge_count <= 0;
        have_prev <= 1'b1;
      end else begin
        // no edge: increment interval counter and deassert detection
        edge_count <= (16 > 1 ? 16 : 1)'(edge_count + 1);
        jitter_detected <= 1'b0;
      end
      // update sampled previous system clock at end of cycle (schedules new prev value)
      prev_system_clk <= system_clk;
    end
  end

endmodule

