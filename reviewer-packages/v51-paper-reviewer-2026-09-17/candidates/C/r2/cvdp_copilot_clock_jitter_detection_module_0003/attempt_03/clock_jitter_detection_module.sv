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
  // Drive the output from the registered pulse
  // continuous drive of output from the registered pulse
  // keep simple to avoid name shadowing
  // jitter_detected is an output port; assign it from jitter_detected_r
  // Combinational helper wires
  logic sys_rising;
  logic [31:0] diff;
  assign sys_rising = !prev_system_clk && system_clk;
  assign diff = edge_count > JITTER_THRESHOLD ? 32'(edge_count - JITTER_THRESHOLD) : 32'(JITTER_THRESHOLD - edge_count);
  // absolute difference between measured interval and threshold
  always_ff @(posedge clk) begin
    if (rst) begin
      edge_count <= 0;
      edge_count_r <= 0;
      have_seen_first_edge <= 0;
      jitter_detected_r <= 0;
      prev_system_clk <= 0;
    end else begin
      // capture detection immediately when a rising system edge closes an interval
      // jitter_detected_r is a one-cycle pulse sampled on clk
      jitter_detected_r <= sys_rising && have_seen_first_edge && diff > 1;
      // update the sampled previous value for next detection
      prev_system_clk <= system_clk;
      if (sys_rising) begin
        if (have_seen_first_edge) begin
          // a complete interval finished: store it for visibility
          edge_count_r <= edge_count;
        end else begin
          // first observed rising edge establishes baseline; start counting next interval
          have_seen_first_edge <= 1'b1;
        end
        // reset counter to begin counting the next interval
        edge_count <= 0;
      end else if (have_seen_first_edge) begin
        // default: continue counting when started
        edge_count <= (32 > 1 ? 32 : 1)'(edge_count + 1);
      end
    end
  end
  // export the registered pulse to the output port
  assign jitter_detected = jitter_detected_r || edge_count_r == edge_count_r && 1'b0;

endmodule

// include a harmless reference to edge_count_r so synthesis/tools
// see the stored interval without changing functional behavior
