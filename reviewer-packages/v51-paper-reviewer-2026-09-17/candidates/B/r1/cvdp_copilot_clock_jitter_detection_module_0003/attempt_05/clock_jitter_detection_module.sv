module clock_jitter_detection_module #(
    parameter int unsigned JITTER_THRESHOLD = 5
)(
    input  logic clk,
    input  logic system_clk,
    input  logic rst,
    /* verilator lint_off PROCASSINIT */
    output logic jitter_detected = 1'b0
    /* verilator lint_on PROCASSINIT */
);

    // Internal registers (give safe simulation defaults to avoid X on startup).
    /* verilator lint_off PROCASSINIT */
    logic [31:0] edge_count = 32'd0;      // counts clk cycles since last detected rising edge
    // edge_count_r is maintained for history/inspection; silence unused-signal lint
    /* verilator lint_off UNUSEDSIGNAL */
    logic [31:0] edge_count_r = 32'd0;    // stores previous measured interval
    /* verilator lint_on UNUSEDSIGNAL */
    logic prev_system_clk = 1'b0;        // sampled previous system_clk for edge detection
    logic seen_edge = 1'b0;              // indicates we've seen at least one rising edge
    logic detect_q = 1'b0;               // one-cycle registered detection pulse (consistent latency)
    /* verilator lint_on PROCASSINIT */

    // detection pipeline:
    // jitter_detected is asserted for one clk cycle when an interval violates
    // the acceptable tolerance. We drive the output directly from the
    // interval check in the sequential block so the module has a consistent
    // one-cycle latency.

    always_ff @(posedge clk) begin
        if (rst) begin
            prev_system_clk   <= 1'b0;
            edge_count        <= 32'd0;
            edge_count_r      <= 32'd0;
            seen_edge         <= 1'b0;
            detect_q          <= 1'b0;
            jitter_detected   <= 1'b0;
        end else begin
            // drive output from detect_q to provide a consistent one-cycle latency
            jitter_detected <= detect_q;
            // default detect_q low; set to 1 when a violation is observed this cycle
            detect_q <= 1'b0;

            // detect rising edge of system_clk using sampled previous value
            // prev_system_clk holds the sample from the previous clk cycle
            if ((!prev_system_clk) && system_clk) begin
                // completed an interval: edge_count holds cycles since last detected rising edge
                if (!seen_edge) begin
                    // first observed rising edge establishes baseline; no comparison
                    seen_edge      <= 1'b1;
                    edge_count_r   <= edge_count;
                end else begin
                    // store measured interval and evaluate tolerance
                    edge_count_r <= edge_count;
                    // acceptable when distance from threshold is <= 1
                    // out-of-range if greater than JITTER_THRESHOLD+1 or less than JITTER_THRESHOLD-1
                    if ((edge_count > (JITTER_THRESHOLD + 1)) || ((edge_count + 32'd1) < JITTER_THRESHOLD)) begin
                        // request a one-cycle pulse next cycle
                        detect_q <= 1'b1;
                    end
                end

                // reset counter to start measuring next interval (start from zero on next clk)
                edge_count <= 32'd0;
            end else begin
                // not an edge: increment counter counting cycles since last rising edge
                edge_count <= edge_count + 32'd1;
            end

            // update prev sample for next cycle
            prev_system_clk <= system_clk;
        end
    end

endmodule
