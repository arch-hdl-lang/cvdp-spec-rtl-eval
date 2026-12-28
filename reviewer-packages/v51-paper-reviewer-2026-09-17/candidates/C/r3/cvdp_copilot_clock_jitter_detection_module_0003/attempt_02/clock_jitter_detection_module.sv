module clock_jitter_detection_module #(
  parameter int JITTER_THRESHOLD = 5,
  localparam int COUNT_W = 16,
  localparam int ALLOW_MIN_C = JITTER_THRESHOLD > 1 ? JITTER_THRESHOLD - 1 : 0,
  localparam int ALLOW_MAX_C = JITTER_THRESHOLD + 1
) (
  input logic clk,
  input logic system_clk,
  input logic rst,
  output logic jitter_detected
);

  // single-cycle pulse output when jitter is detected (1-cycle registered output)
  // default reset for regs in this module
  // counter width: 16 bits (sufficient for typical inter-edge counts)
  // internal registers
  logic prev_system_clk;
  logic [COUNT_W-1:0] edge_count;
  logic [COUNT_W-1:0] edge_count_r;
  logic last_edge_valid;
  // internal pulse register (drives output); kept separate for clarity
  logic jitter_pulse;
  // precompute allowable bounds (const-int arithmetic)
  // (Comparisons below widen the runtime counter to 32 bits to match the
  // compile-time const bounds and avoid width-expansion/truncation warnings.)
  // sequential logic synchronized to clk
  always_ff @(posedge clk) begin
    if (rst) begin
      edge_count <= 0;
      edge_count_r <= 0;
      jitter_detected <= 0;
      jitter_pulse <= 0;
      last_edge_valid <= 0;
      prev_system_clk <= 0;
    end else begin
      if (rst) begin
        prev_system_clk <= 1'b0;
        edge_count <= 0;
        edge_count_r <= 0;
        last_edge_valid <= 1'b0;
        jitter_pulse <= 1'b0;
        jitter_detected <= 1'b0;
      end else begin
        // sample the system clock for next-edge detection
        prev_system_clk <= system_clk;
        // detect rising edge of system_clk as sampled on clk
        if (!prev_system_clk && system_clk) begin
          // On a sampled rising edge: use the previously-stored interval (edge_count_r)
          // for comparison. The first rising stores a baseline and does not trigger.
          if (last_edge_valid) begin
            // compare the stored previous interval against the allowed window
            if (32'($unsigned(edge_count_r)) < ALLOW_MIN_C || 32'($unsigned(edge_count_r)) > ALLOW_MAX_C) begin
              jitter_pulse <= 1'b1;
            end else begin
              jitter_pulse <= 1'b0;
            end
            // update stored previous interval with the newly completed one
            edge_count_r <= edge_count;
          end else begin
            // first observed rising edge: establish baseline
            edge_count_r <= edge_count;
            last_edge_valid <= 1'b1;
            jitter_pulse <= 1'b0;
          end
          // reset counter to begin measuring next interval
          edge_count <= 0;
        end else begin
          // no edge: continue counting
          edge_count <= (COUNT_W > 1 ? COUNT_W : 1)'(edge_count + 1);
          // ensure pulse cleared while counting
          jitter_pulse <= 1'b0;
        end
      end
    end
  end
  // drive the exported output synchronously: present the pulse for one clk
  always_ff @(posedge clk) begin
    if (rst) begin
      jitter_detected <= 0;
      jitter_pulse <= 0;
    end else begin
      if (rst) begin
        jitter_detected <= 1'b0;
      end else begin
        jitter_detected <= jitter_pulse;
        // clear internal pulse after it has been sampled to guarantee single-cycle width
        if (jitter_pulse) begin
          jitter_pulse <= 1'b0;
        end
      end
    end
  end

endmodule

