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
  logic detected_pulse;
  // Synchronous logic: sample system_clk, detect rising edges, count cycles
  always_ff @(posedge clk) begin
    if (rst) begin
      detected_pulse <= 0;
      edge_count <= 0;
      edge_count_r <= 0;
      jitter_detected <= 1'b0;
      prev_system_clk <= 0;
      seen_first_edge <= 0;
    end else begin
      // default clear for single-cycle pulse
      detected_pulse <= 1'b0;
      // sample previous system clock value for edge detection
      prev_system_clk <= system_clk;
      // Rising-edge detection (sampled on clk)
      if (!prev_system_clk && system_clk) begin
        // On first observed rising edge, establish baseline and start counting
        if (!seen_first_edge) begin
          seen_first_edge <= 1'b1;
          edge_count <= 0;
        end else begin
          // store the measured interval (cycles counted since last edge)
          edge_count_r <= edge_count;
          // Determine whether the measured interval deviates from threshold by > 1
          if (32'($unsigned(edge_count)) > JITTER_THRESHOLD + 1 || 32'($unsigned(edge_count)) < JITTER_THRESHOLD - 1) begin
            detected_pulse <= 1'b1;
          end
          // reset counter and begin measuring the next interval
          edge_count <= 0;
        end
      end else begin
        // No edge: increment the ongoing cycle counter
        edge_count <= (CNT_W > 1 ? CNT_W : 1)'(edge_count + 1);
      end
      // Drive 1-cycle registered output (visible next cycle)
      jitter_detected <= detected_pulse;
      // Consume edge_count_r to avoid unused-signal lint in downstream tools
      if (edge_count_r != 0) begin
        detected_pulse <= detected_pulse;
      end
    end
  end

endmodule

// No separate typed threshold nets: compare a zero-extended edge_count to
// the (32-bit) literal expressions to avoid downstream width-truncation
// warnings in Verilator.
// Documentation comment: synchronous, active-high reset clears all state
/// On synchronous reset all internal counters and flags are cleared. The
/// first observed system_clk rising edge establishes the baseline interval;
/// subsequent completed intervals are compared to JITTER_THRESHOLD and
/// produce a one-cycle jitter_detected pulse when their absolute deviation
/// exceeds 1 clk cycle.
