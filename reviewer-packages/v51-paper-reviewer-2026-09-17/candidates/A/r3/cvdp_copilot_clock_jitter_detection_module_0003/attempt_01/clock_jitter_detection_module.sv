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
  always_ff @(posedge clk) begin
    if (rst) begin
      jitter_detected <= 1'b0;
    end else begin
      // synchronous reset clears history and outputs
      if (rst) begin
        jitter_detected <= 1'b0;
      end else if (sys_rising) begin
        // update sampled previous clock for next cycle
        // On each detected rising edge, compare the measured interval if we have one
        if (have_prev) begin
          // flag jitter when difference is greater than 1
          if (diff > 1) begin
            jitter_detected <= 1'b1;
          end else begin
            jitter_detected <= 1'b0;
          end
        end else begin
          // first complete interval establishes baseline; do not assert
          jitter_detected <= 1'b0;
        end
      end else begin
        // record previous interval and restart counting for next interval
        // not an edge: keep counting clk cycles
        // ensure output is low unless an edge sets it
        jitter_detected <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      prev_system_clk <= 1'b0;
      edge_count <= 0;
      edge_count_r <= 0;
      have_prev <= 1'b0;
    end else begin
      prev_system_clk <= system_clk;
      if (sys_rising) begin
        edge_count_r <= edge_count;
        edge_count <= 0;
        have_prev <= 1'b1;
      end else begin
        edge_count <= (16 > 1 ? 16 : 1)'(edge_count + 1);
      end
    end
  end

endmodule

