module clock_jitter_detection_module #(
    parameter int unsigned JITTER_THRESHOLD = 5
)(
    input  logic clk,
    input  logic system_clk,
    input  logic rst,
    output logic jitter_detected
);

    // Internal registers
    logic [31:0] edge_count;      // counts clk cycles since last detected rising edge
    // edge_count_r is maintained for history/inspection; silence unused-signal lint
    /* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] edge_count_r;    // stores previous measured interval
    /* verilator lint_on UNUSEDSIGNAL */
    logic prev_system_clk;        // sampled previous system_clk for edge detection
    logic seen_edge;              // indicates we've seen at least one rising edge

    // Default output
    always_ff @(posedge clk) begin
        if (rst) begin
            prev_system_clk   <= 1'b0;
            edge_count        <= 32'd0;
            edge_count_r      <= 32'd0;
            seen_edge         <= 1'b0;
            jitter_detected   <= 1'b0;
        end else begin
            // detect rising edge of system_clk using sampled previous value
            // update prev sample for next cycle
            prev_system_clk <= system_clk;

            if ((!prev_system_clk) && system_clk) begin
                if (!seen_edge) begin
                    // First observed rising edge establishes baseline; no comparison
                    seen_edge       <= 1'b1;
                    edge_count_r    <= 32'd0; // no previous interval
                    jitter_detected <= 1'b0;
                end else begin
                    // Completed an interval: edge_count holds cycles since last edge
                    edge_count_r <= edge_count;

                    // Compare measured interval to threshold: acceptable if within +/-1
                    // Produce a one-cycle pulse when deviation > 1
                    if ((edge_count > (JITTER_THRESHOLD + 1)) || ((edge_count + 32'd1) < JITTER_THRESHOLD)) begin
                        jitter_detected <= 1'b1;
                    end else begin
                        jitter_detected <= 1'b0;
                    end
                end

                // Reset counter to start measuring next interval
                edge_count <= 32'd0;
            end else begin
                // Not an edge: increment counter counting cycles since last rising edge
                edge_count <= edge_count + 32'd1;
                // Clear detection output when not asserted by an edge
                jitter_detected <= 1'b0;
            end
        end
    end

endmodule
