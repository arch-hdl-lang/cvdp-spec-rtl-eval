// glitch_free_mux.sv
// Glitch-free clock switching between clk1 and clk2 per specification.

module glitch_free_mux(
    input  wire clk1,
    input  wire clk2,
    input  wire sel,    // 0 -> clk1, 1 -> clk2 (synchronous to one of the clocks)
    input  wire rst_n,  // async active-low reset
    output wire clkout
);

    // Enables are controlled only in their respective clock domains.
    // en1 is updated on clk1, en2 on clk2.
    logic en1;
    logic en2;

    // Synchronized views of the opposite domain enables to avoid races.
    // Each is a two-flop synchronizer sampled in the receiving domain.
    logic en1_sync2_q, en1_sync2_qq;
    logic en2_sync1_q, en2_sync1_qq;

    // clk1 domain control
    /* verilator lint_off BLKSEQ */
    always @(posedge clk1 or negedge rst_n) begin
        if (!rst_n) begin
            en1           = 1'b0;
            en2_sync1_q   = 1'b0;
            en2_sync1_qq  = 1'b0;
        end else begin
            // Use blocking updates for the local enable so that a change
            // triggered by this rising edge is visible immediately to the
            // continuous output expression. This helps the first posedge
            // after a sel change to be forwarded without missing the edge.
            if (en1 && sel) begin
                en1 = 1'b0;
            end
            else if (!en1 && !en2_sync1_qq && (sel == 1'b0)) begin
                en1 = 1'b1;
            end
        end
    end
    /* verilator lint_on BLKSEQ */

    // clk2 domain control
    /* verilator lint_off BLKSEQ */
    always @(posedge clk2 or negedge rst_n) begin
        if (!rst_n) begin
            en2           = 1'b0;
            en1_sync2_q   = 1'b0;
            en1_sync2_qq  = 1'b0;
        end else begin
            // See note above: use blocking assignment for the local enable so
            // the domain sees its change immediately and the output can
            // reflect the clock edge that caused the change.
            if (en2 && (sel == 1'b0)) begin
                en2 = 1'b0;
            end
            else if (!en2 && !en1_sync2_qq && (sel == 1'b1)) begin
                en2 = 1'b1;
            end
        end
    end
    /* verilator lint_on BLKSEQ */

    // Synchronize en1 into clk2 domain
    always @(posedge clk2 or negedge rst_n) begin
        if (!rst_n) begin
            en1_sync2_q  <= 1'b0;
            en1_sync2_qq <= 1'b0;
        end else begin
            en1_sync2_q  <= en1;
            en1_sync2_qq <= en1_sync2_q;
        end
    end

    // Synchronize en2 into clk1 domain
    always @(posedge clk1 or negedge rst_n) begin
        if (!rst_n) begin
            en2_sync1_q  <= 1'b0;
            en2_sync1_qq <= 1'b0;
        end else begin
            en2_sync1_q  <= en2;
            en2_sync1_qq <= en2_sync1_q;
        end
    end

    // Drive output low during reset; otherwise output selected clock gated by its enable.
    assign clkout = (rst_n) ? ((clk1 & en1) | (clk2 & en2)) : 1'b0;

endmodule
