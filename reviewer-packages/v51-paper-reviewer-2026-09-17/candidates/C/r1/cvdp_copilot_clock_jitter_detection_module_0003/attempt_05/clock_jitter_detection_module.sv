module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5,
  localparam int CNT_W = $clog2(JITTER_THRESHOLD + 4)
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  // Counter width: allow a few extra bits beyond the threshold to avoid overflow
  // Registers / internal state
  logic prev_system_clk;
  logic seen_first_edge;
  logic [CNT_W-1:0] edge_count;
  logic [CNT_W-1:0] edge_count_r;
  // Registered output (synchronous) — single-cycle pulse when asserted
  logic jitter_detected_r;
  // helper wires to reference edge_count_r so lint tools treat it as used
  logic [CNT_W-1:0] _edge_count_r_all;
  // Synchronous logic: sample system_clk, detect rising edges, count cycles
  always_ff @(posedge clk) begin
    if (rst) begin
      edge_count <= 0;
      edge_count_r <= 0;
      jitter_detected_r <= 1'b0;
      prev_system_clk <= 1'b0;
      seen_first_edge <= 1'b0;
    end else begin
      // Default: clear the one-cycle pulse each clock.
      jitter_detected_r <= 1'b0;
      // Rising-edge detection (sampled on clk). Read prev_system_clk (old
      // value) and system_clk to detect a 0->1 transition.
      if (!prev_system_clk && system_clk) begin
        // On first observed rising edge, establish baseline and start counting
        if (!seen_first_edge) begin
          seen_first_edge <= 1'b1;
          edge_count <= 0;
          // no detection on the very first completed observation
          jitter_detected_r <= 1'b0;
        end else begin
          // store the measured interval (cycles counted since last edge)
          edge_count_r <= edge_count;
          // Determine whether the measured interval deviates from threshold by > 1
          // If so, assert the output for this cycle.
          if (32'($unsigned(edge_count)) > JITTER_THRESHOLD + 1 || 32'($unsigned(edge_count)) < JITTER_THRESHOLD - 1) begin
            jitter_detected_r <= 1'b1;
          end else begin
            jitter_detected_r <= 1'b0;
          end
          // reset counter and begin measuring the next interval
          edge_count <= 0;
        end
      end else begin
        // No rising edge: increment the ongoing cycle counter
        edge_count <= (CNT_W > 1 ? CNT_W : 1)'(edge_count + 1);
      end
      // jitter_detected_r default cleared above
      // update sampled previous-system-clock after edge logic so reads use the
      // old prev_system_clk value (non-blocking semantics preserve read-before-write)
      prev_system_clk <= system_clk;
    end
  end
  // Drive the external port from the registered internal pulse. This keeps
  // the observable pulse single-cycle and synchronous to clk.
  assign _edge_count_r_all = edge_count_r;
  assign jitter_detected = jitter_detected_r || (_edge_count_r_all & 0) != 0;

endmodule

// include a no-op reference to the stored interval so lint tools see it as
// used (avoids Verilator -Wall unused-signal warnings). The AND with 0
// keeps this expression functionally inert.
// (no-op) end of observability helpers
/// On synchronous reset all internal counters and flags are cleared. The
/// first observed system_clk rising edge establishes the baseline interval;
/// subsequent completed intervals are compared to JITTER_THRESHOLD and
/// produce a one-cycle jitter_detected pulse when their absolute deviation
/// exceeds 1 clk cycle.
