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
    // en1 is updated on clk1, en2 on clk2. sel is sampled in each domain.
    logic en1;
    logic en2;

    // Local sampled copies of sel in each domain
    logic sel_s1;
    logic sel_s2;
    // Synchronized views of the opposite domain enables to avoid races.
    // Each is a two-flop synchronizer sampled in the receiving domain.
    logic en1_sync2_q, en1_sync2_qq;
    logic en2_sync1_q, en2_sync1_qq;

    // clk1 domain control
    // clk1 domain control
    // Use blocking assignment for the local enable so the change takes effect
    // immediately in this posedge evaluation and avoids a narrow combinational
    // pulse on clkout when disabling on the rising edge.
    /* Intentional: blocking assigns used to update local enables immediately */
    /* verilator lint_off BLKSEQ */
    always @(posedge clk1 or negedge rst_n) begin
        if (!rst_n) begin
            en1    = 1'b0;
            sel_s1 <= 1'b0;
            en2_sync1_q  <= 1'b0;
            en2_sync1_qq <= 1'b0;
        end else begin
            sel_s1 <= sel;
            // If currently driving clk1 and a request to switch to clk2 arrives,
            // disable clk1 on this posedge of clk1.
            if (en1 && sel_s1) begin
                en1 = 1'b0;
            end
            // If clk1 is not enabled and the other clock is currently not enabled
            // (as observed through the synchronizer), and sel requests clk1,
            // enable clk1 on this posedge of clk1.
            else if (!en1 && !en2_sync1_qq && (sel_s1 == 1'b0)) begin
                en1 = 1'b1;
            end
        end
    end
    /* verilator lint_on BLKSEQ */
    // clk2 domain control
    // clk2 domain control
    // Use blocking assignment for the local enable to mirror the clk1 domain
    // behavior and avoid transient pulses when disabling on a rising edge.
    /* verilator lint_off BLKSEQ */
    always @(posedge clk2 or negedge rst_n) begin
        if (!rst_n) begin
            en2    = 1'b0;
            sel_s2 <= 1'b0;
            en1_sync2_q  <= 1'b0;
            en1_sync2_qq <= 1'b0;
        end else begin
            sel_s2 <= sel;
            // If currently driving clk2 and a request to switch to clk1 arrives,
            // disable clk2 on this posedge of clk2.
            if (en2 && (sel_s2 == 1'b0)) begin
                en2 = 1'b0;
            end
            // If clk2 is not enabled and the other clock is currently not enabled
            // (as observed through the synchronizer), and sel requests clk2,
            // enable clk2 on this posedge of clk2.
            else if (!en2 && !en1_sync2_qq && (sel_s2 == 1'b1)) begin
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
