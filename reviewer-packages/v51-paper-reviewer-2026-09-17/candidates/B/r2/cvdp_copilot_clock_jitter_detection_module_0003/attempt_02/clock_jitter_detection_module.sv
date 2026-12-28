module clock_jitter_detection_module #(
    parameter JITTER_THRESHOLD = 5    // Threshold (in clock cycles) for detecting jitter
)(
    input  logic clk,               // Input clock
    input  logic system_clk,        // Input system clock
    input  logic rst,               // Active high synchronous reset
    output logic jitter_detected    // Output flag indicating jitter detection (1-cycle pulse)
);

    // Internal signals
    logic [31:0] edge_count;        // Counts clk cycles since last detected rising edge
    /* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] edge_count_r;      // Stores the last measured interval (kept for observability)
    /* verilator lint_on UNUSEDSIGNAL */
    logic prev_system_clk;          // Previous sampled state of system_clk
    logic first_edge_seen;          // Indicates we have seen the first rising edge

    // Compute lower bound for acceptable interval (JITTER_THRESHOLD - 1, saturate at 0)
    localparam integer LOWER_BOUND = (JITTER_THRESHOLD > 0) ? (JITTER_THRESHOLD - 1) : 0;

    // Synchronous logic sampled on primary clock
    always @(posedge clk) begin
        if (rst) begin
            prev_system_clk <= 1'b0;
            edge_count <= 32'd0;
            edge_count_r <= 32'd0;
            jitter_detected <= 1'b0;
            first_edge_seen <= 1'b0;
        end else begin
            // Default: clear one-cycle pulse unless set below
            jitter_detected <= 1'b0;

            // Detect rising edge of system_clk by comparing sampled previous value
            if (~prev_system_clk && system_clk) begin
                // We have a rising edge; the interval measured is 'edge_count + 1' to count
                // the clk cycle that contains the rising sample (inclusive count).
                logic [31:0] measured_interval;
                measured_interval = edge_count + 32'd1;

                if (first_edge_seen) begin
                    edge_count_r <= measured_interval;
                    // If measured interval deviates from threshold by more than 1, flag jitter
                    if ((measured_interval > (JITTER_THRESHOLD + 1)) || (measured_interval < LOWER_BOUND)) begin
                        jitter_detected <= 1'b1;
                    end
                end else begin
                    // First observed rising edge establishes baseline; no check this time
                    first_edge_seen <= 1'b1;
                    edge_count_r <= measured_interval;
                end
                // Reset counter to begin measuring next interval
                edge_count <= 32'd0;
            end else begin
                // No rising edge this cycle: continue counting (saturates naturally by width)
                edge_count <= edge_count + 32'd1;
            end

            // Update previous sampled system clock
            prev_system_clk <= system_clk;
        end
    end

endmodule
