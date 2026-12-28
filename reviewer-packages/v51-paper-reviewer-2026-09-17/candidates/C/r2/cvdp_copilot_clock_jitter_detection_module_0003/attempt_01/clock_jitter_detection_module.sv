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
  // Expose registered pulse on output. Include a harmless reference to
  // edge_count_r so tools/synthesis see the stored interval without
  // affecting functional behavior.
  assign jitter_detected = jitter_detected_r || edge_count_r == edge_count_r && 1'b0;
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
      // update the sampled previous value for next detection
      prev_system_clk <= system_clk;
      if (sys_rising) begin
        if (have_seen_first_edge) begin
          // a complete interval finished: store it and check against threshold
          edge_count_r <= edge_count;
          if (diff > 1) begin
            jitter_detected_r <= 1'b1;
          end else begin
            jitter_detected_r <= 1'b0;
          end
        end else begin
          // first observed rising edge establishes baseline; start counting next interval
          have_seen_first_edge <= 1'b1;
          jitter_detected_r <= 1'b0;
        end
        // reset counter to begin counting the next interval
        edge_count <= 0;
      end else begin
        // default: clear detection pulse and continue counting when started
        jitter_detected_r <= 1'b0;
        if (have_seen_first_edge) begin
          edge_count <= (32 > 1 ? 32 : 1)'(edge_count + 1);
        end
      end
    end
  end

endmodule

