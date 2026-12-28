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
  // Internal state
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
  assign diff = edge_count >= thr ? 16'(edge_count - thr) : 16'(thr - edge_count);
  // single synchronous process: update sampling, counters, and detection in one clocked block
  always_ff @(posedge clk) begin
    if (rst) begin
      jitter_detected <= 1'b0;
    end else begin
      // reset is provided by the port declarations (reset rst => ...); avoid nested reset branches
      // sample previous system clock for edge detection
      // default: keep counting unless an edge resets the counter
      if (sys_rising) begin
        // when a rising edge is observed, compare the just-completed interval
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
      end else begin
        // record the completed interval and restart counting for the next interval
        // no edge: increment interval counter and deassert detection
        jitter_detected <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    prev_system_clk <= system_clk;
    if (sys_rising) begin
      edge_count_r <= edge_count;
      edge_count <= 0;
      have_prev <= 1'b1;
    end else begin
      edge_count <= (16 > 1 ? 16 : 1)'(edge_count + 1);
    end
  end

endmodule

