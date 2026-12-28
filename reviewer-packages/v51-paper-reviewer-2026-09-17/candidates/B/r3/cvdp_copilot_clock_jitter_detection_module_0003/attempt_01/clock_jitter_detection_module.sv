module clock_jitter_detection_module #(
    parameter int JITTER_THRESHOLD = 5
)(
    input  logic clk,
    input  logic system_clk,
    input  logic rst,
    output logic jitter_detected
);

    // Internal signals
    /* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] edge_count, edge_count_r;
    /* verilator lint_on UNUSEDSIGNAL */
    logic prev_system_clk;
    logic seen_first_edge;
    logic jitter_detected_reg;

    // Synchronous logic: sample system_clk and count cycles between rising edges
    always @(posedge clk) begin
        if (rst) begin
            prev_system_clk      <= 1'b0;
            edge_count           <= 32'd0;
            edge_count_r         <= 32'd0;
            seen_first_edge      <= 1'b0;
            jitter_detected_reg  <= 1'b0;
        end else begin
            // Default: clear detection unless we set it below
            jitter_detected_reg <= 1'b0;

            // Detect rising edge of system_clk (sampled on clk)
            if (!prev_system_clk && system_clk) begin
                // Measured cycles between edges: include the cycles that elapsed since last edge
                // measured = edge_count + 1
                edge_count_r <= edge_count + 32'd1;

                if (!seen_first_edge) begin
                    // establish baseline, don't flag on the first observed edge
                    seen_first_edge <= 1'b1;
                end else begin
                    // Compare measured interval to threshold with tolerance of 1
                    // Deviation > 1 -> jitter
                    if ((edge_count + 32'd1) > (JITTER_THRESHOLD + 1)) begin
                        jitter_detected_reg <= 1'b1;
                    end else if ((JITTER_THRESHOLD > 1) && ((edge_count + 32'd1) < (JITTER_THRESHOLD - 1))) begin
                        jitter_detected_reg <= 1'b1;
                    end else begin
                        jitter_detected_reg <= 1'b0;
                    end
                end

                // Reset counter to start measuring next interval
                edge_count <= 32'd0;
            end else begin
                // No system_clk rising edge this cycle: keep counting
                edge_count <= edge_count + 32'd1;
            end

            // update previous sampled system_clk
            prev_system_clk <= system_clk;
        end
    end

    // Output
    assign jitter_detected = jitter_detected_reg;

endmodule
