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

  logic is_rising;
  logic [COUNT_W-1:0] measured;
  logic [COUNT_W-1:0] thr;
  // synchronous active-high reset
  // one-cycle registered output (visible one cycle after assignment)
  // inner doc
  //! Samples `system_clk` on `clk` rising, detects rising transitions using
  //! a one-flop history. Counts cycles between edges and compares the measured
  //! interval to JITTER_THRESHOLD; pulses `jitter_detected` when |measured -
  //! JITTER_THRESHOLD| > 1.
  // Width to hold thresholds and counters (add margin)
  // Registers
  logic prev_system_clk;
  logic seen_first_edge;
  logic [COUNT_W-1:0] edge_count;
  logic [COUNT_W-1:0] edge_count_r;
  // combinational helpers (module scope lets are allowed)
  assign is_rising = !prev_system_clk && system_clk;
  assign measured = edge_count;
  // bind threshold to the same width to avoid widening in generated SV
  assign thr = COUNT_W'(JITTER_THRESHOLD);
  // Default sequential clock
  always_ff @(posedge clk) begin
    if (rst) begin
      jitter_detected <= 0;
    end else begin
      if (rst) begin
      end else if (is_rising) begin
        // jitter_detected is reset by the port reset binding above
        // update history (samples occur at clock edge; prev_system_clk is old)
        // measured interval is the number of clk cycles counted since last edge
        if (seen_first_edge) begin
          // store measured interval and compare to threshold
          // jitter if measured differs from threshold by more than 1
          if (measured > (COUNT_W > 1 ? COUNT_W : 1)'(thr + 1) || thr > (COUNT_W > 1 ? COUNT_W : 1)'(measured + 1)) begin
            // assert one-cycle pulse (visible next cycle due to pipe_reg latency)
            jitter_detected <= 1'b1;
          end else begin
            jitter_detected <= 1'b0;
          end
        end else begin
          // first observed rising edge establishes baseline; no comparison yet
          jitter_detected <= 1'b0;
        end
      end else begin
        // reset counter to start counting next interval
        // no rising edge: increment cycle counter
        jitter_detected <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      prev_system_clk <= 1'b0;
      seen_first_edge <= 1'b0;
      edge_count <= 0;
      edge_count_r <= 0;
    end else begin
      prev_system_clk <= system_clk;
      if (is_rising) begin
        if (seen_first_edge) begin
          edge_count_r <= measured;
        end else begin
          seen_first_edge <= 1'b1;
        end
        edge_count <= 0;
      end else begin
        edge_count <= (COUNT_W > 1 ? COUNT_W : 1)'(edge_count + 1);
      end
    end
  end

endmodule

