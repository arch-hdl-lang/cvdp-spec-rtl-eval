//! ---
//! spec_md: doc/specs/clock_jitter_detection_module.md
//! tags: [clock, jitter, monitor]
//! ---
//!
//! Clock jitter detection module: measures number of `clk` cycles between
//! consecutive sampled rising edges of `system_clk` and emits a one-cycle
//! pulse when the measured interval differs from JITTER_THRESHOLD by more
//! than one cycle.
/// Detects clock jitter by counting `clk` cycles between sampled rising
/// edges of `system_clk` and asserting a one-cycle pulse when the interval
/// deviates from the configured threshold by more than one cycle.
module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5,
  localparam int COUNT_W = $clog2(JITTER_THRESHOLD + 4)
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  logic [COUNT_W-1:0] thr;
  logic is_rising;
  // synchronous active-high reset
  // registered 1-cycle output driven synchronously
  // inner doc
  //! Samples `system_clk` on `clk` rising, detects rising transitions using
  //! a one-flop history. Counts cycles between edges and compares the measured
  //! interval to JITTER_THRESHOLD; pulses `jitter_detected` when |measured -
  //! JITTER_THRESHOLD| > 1.
  // Width to hold thresholds and counters (add margin)
  // make regs reset by default synchronously
  // Registers
  logic prev_system_clk;
  logic seen_first_edge;
  logic [COUNT_W-1:0] edge_count;
  logic [COUNT_W-1:0] edge_count_r;
  // combinational helpers
  assign thr = COUNT_W'(JITTER_THRESHOLD);
  assign is_rising = !prev_system_clk && system_clk;
  // Default sequential clock
  always_ff @(posedge clk) begin
    if (rst) begin
      edge_count <= 0;
      edge_count_r <= 0;
      jitter_detected <= 1'b0;
      prev_system_clk <= 0;
      seen_first_edge <= 0;
    end else begin
      if (is_rising) begin
        // measured interval is the number of clk cycles since previous sampled rising
        // compare the freshly measured interval (edge_count)
        if (seen_first_edge) begin
          if (edge_count > (COUNT_W > 1 ? COUNT_W : 1)'(thr + 1) || thr > (COUNT_W > 1 ? COUNT_W : 1)'(edge_count + 1)) begin
            // assert the registered output for one cycle
            jitter_detected <= 1'b1;
          end else begin
            jitter_detected <= 1'b0;
          end
          // capture the just-completed interval
          edge_count_r <= edge_count;
        end else begin
          // first edge establishes baseline; do not assert
          seen_first_edge <= 1'b1;
          jitter_detected <= 1'b0;
          // store baseline interval
          edge_count_r <= edge_count;
        end
        // reset counter for next interval
        edge_count <= 0;
      end else begin
        // count clk cycles between rising edges
        edge_count <= (COUNT_W > 1 ? COUNT_W : 1)'(edge_count + 1);
        // ensure output is deasserted except the detection cycle
        jitter_detected <= 1'b0;
      end
      // update history at the end of the cycle
      prev_system_clk <= system_clk;
    end
  end

endmodule

