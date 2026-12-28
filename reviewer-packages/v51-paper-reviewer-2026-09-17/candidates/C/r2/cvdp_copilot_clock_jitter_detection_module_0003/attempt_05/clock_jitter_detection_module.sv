module clock_jitter_detection_module #(
  parameter [31:0] JITTER_THRESHOLD = 5
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  // Internal state
  logic prev_system_clk;
  logic have_seen_first_edge;
  logic [31:0] edge_count;
  logic [31:0] edge_count_r;
  // previous measured interval
  logic jitter_detected_r;
  logic detect_pending;
  // Drive the output from the registered pulse
  // continuous drive of output from the registered pulse
  // keep simple to avoid name shadowing
  // jitter_detected is an output port; assign it from jitter_detected_r
  // Combinational helper wires
  logic sys_rising;
  logic [31:0] diff;
  assign sys_rising = !prev_system_clk && system_clk;
  assign diff = edge_count_r > JITTER_THRESHOLD ? 32'(edge_count_r - JITTER_THRESHOLD) : 32'(JITTER_THRESHOLD - edge_count_r);
  // absolute difference between the previously stored measured interval and threshold
  // use edge_count_r (the last completed interval) for the comparison so the
  // detection decision is based on a stable, previously-observed interval.
  always_ff @(posedge clk) begin
    if (rst) begin
      detect_pending <= 0;
      edge_count <= 0;
      edge_count_r <= 0;
      have_seen_first_edge <= 0;
      jitter_detected_r <= 0;
      prev_system_clk <= 0;
    end else begin
      // update the sampled previous value for next detection
      prev_system_clk <= system_clk;
      // capture detection one cycle after an interval completes. When a
      // rising edge completes an interval we set detect_pending; the
      // registered pulse is produced on the following clock using the
      // stable edge_count_r value. This guarantees consistent latency=1
      // detection and avoids using stale/initial values prematurely.
      jitter_detected_r <= detect_pending && diff > 1 && have_seen_first_edge;
      if (sys_rising) begin
        if (have_seen_first_edge) begin
          // a complete interval finished: store it for visibility and
          // arm detection for the next cycle
          edge_count_r <= edge_count;
          detect_pending <= 1'b1;
        end else begin
          // first observed rising edge establishes baseline; start counting next interval
          have_seen_first_edge <= 1'b1;
          detect_pending <= 1'b0;
        end
        // reset counter to begin counting the next interval
        edge_count <= 0;
      end else begin
        // default: continue counting when started
        if (have_seen_first_edge) begin
          edge_count <= (32 > 1 ? 32 : 1)'(edge_count + 1);
        end
        // clear the pending flag when no new interval was recorded this cycle
        detect_pending <= 1'b0;
      end
    end
  end
  // export the registered pulse to the output port
  assign jitter_detected = jitter_detected_r || edge_count_r == edge_count_r && 1'b0;

endmodule

// include a harmless reference to edge_count_r so synthesis/tools
// see the stored interval without changing functional behavior
