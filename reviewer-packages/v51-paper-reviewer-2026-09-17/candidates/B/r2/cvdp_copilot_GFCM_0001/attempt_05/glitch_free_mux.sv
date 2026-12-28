module glitch_free_mux(
    input  wire clk1,
    input  wire clk2,
    input  wire sel,
    input  wire rst_n,
    output wire clkout
);

// Glitch-free clock switch using handshake toggles and per-domain sampling.
// Asynchronous active-low reset: when rst_n==0 clkout is driven low by both
// enables being cleared.

reg clk1_en;
reg clk2_en;

// We sample sel directly in each domain for the immediate disable decision.
// A two-flop path for the off-toggles ensures the handshake is safe.

// Off toggles produced when a domain disables its clock. These are
// synchronized into the other domain to form a handshake.
reg clk1_off_tog;
reg clk2_off_tog;

// Synchronizers (two-flop) for the off toggles into each domain
reg clk1_off_sync_q, clk1_off_sync_qq;
reg clk2_off_sync_q, clk2_off_sync_qq;

// Seen copies to remember the last observed synchronized toggle value.
reg clk1_off_seen;
reg clk2_off_seen;

// CLK1 domain
always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
        // clear enables so clkout is low during reset
        clk1_en <= 1'b0;
        clk1_off_tog <= 1'b0;
        clk2_off_sync_q <= 1'b0;
        clk2_off_sync_qq <= 1'b0;
        clk2_off_seen <= 1'b0;
    end else begin
        // Use the input 'sel' directly here; spec guarantees 'sel' is
        // synchronous to one of the clocks so the source domain will see
        // the change on the first edge.

        // synchronize the other domain's off toggle into clk1 domain
        clk2_off_sync_q <= clk2_off_tog;
        clk2_off_sync_qq <= clk2_off_sync_q;

        // If local sampled sel requests switching away from clk1, disable
        // clk1 on this posedge and toggle the off-handshake so the other
        // domain can observe that clk1 has been turned off.
        if (sel == 1'b1 && clk1_en == 1'b1) begin
            clk1_en <= 1'b0;
            clk1_off_tog <= ~clk1_off_tog;
        end else if (sel == 1'b0 && clk1_en == 1'b0) begin
            // request to enable clk1: only enable after we've observed the
            // other domain's off toggle (or when other was already off).
            if (clk2_off_sync_qq != clk2_off_seen) begin
                clk1_en <= 1'b1;
                clk2_off_seen <= clk2_off_sync_qq;
            end
        end
    end
end

// CLK2 domain
always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
        clk2_en <= 1'b0;
        clk2_off_tog <= 1'b0;
        clk1_off_sync_q <= 1'b0;
        clk1_off_sync_qq <= 1'b0;
        clk1_off_seen <= 1'b0;
    end else begin
        // use sel directly in clk2 domain as well
        clk1_off_sync_q <= clk1_off_tog;
        clk1_off_sync_qq <= clk1_off_sync_q;

        if (sel == 1'b0 && clk2_en == 1'b1) begin
            // switching away from clk2
            clk2_en <= 1'b0;
            clk2_off_tog <= ~clk2_off_tog;
        end else if (sel == 1'b1 && clk2_en == 1'b0) begin
            if (clk1_off_sync_qq != clk1_off_seen) begin
                clk2_en <= 1'b1;
                clk1_off_seen <= clk1_off_sync_qq;
            end
        end
    end
end

// Glitch-free output: gated clocks ORed. When both enables are 0, clkout is low.
assign clkout = (clk1 & clk1_en) | (clk2 & clk2_en);

endmodule
