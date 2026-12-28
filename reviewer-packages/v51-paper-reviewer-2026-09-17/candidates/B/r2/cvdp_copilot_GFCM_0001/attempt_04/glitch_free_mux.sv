module glitch_free_mux(
    input  wire clk1,
    input  wire clk2,
    input  wire sel,
    input  wire rst_n,
    output wire clkout
);

// Enable registers sampled in each clock domain. Asynchronous active-low reset.
reg clk1_en;
reg clk2_en;
// Registered copies of the gated clocks to avoid combinational gating glitches.
// Synchronize 'sel' into each clock domain to avoid sampling issues when
// 'sel' is driven by one of the clocks.
reg sel_sync1_q, sel_sync1_qq;
reg sel_sync2_q, sel_sync2_qq;
// Handshake toggles to indicate a domain has finished disabling its clock.
reg clk1_disabled_tog;
reg clk2_disabled_tog;
// Synchronizers for the other's disabled toggle.
reg clk1_disabled_sync_q, clk1_disabled_sync_qq;
reg clk2_disabled_sync_q, clk2_disabled_sync_qq;
// Local seen copies to detect toggle edges.
reg clk1_disabled_seen;
reg clk2_disabled_seen;

always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
        clk1_en <= 1'b0;
        clk1_disabled_tog <= 1'b0;
    end
    else begin
        // If the synchronized select requests switching away from clk1,
        // disable clk1 on this posedge and toggle the disabled handshake
        // so the other domain can see that clk1 has been turned off.
        if (sel_sync1_qq == 1'b1 && clk1_en == 1'b1) begin
            clk1_en <= 1'b0;
            clk1_disabled_tog <= ~clk1_disabled_tog;
        end else begin
            // Otherwise, enable clk1 when the synchronized select requests
            // clk1 and we've observed the other domain's disabled toggle
            // (or after reset where seen copies are initialized).
            if (sel_sync1_qq == 1'b0 && clk2_disabled_sync_qq == clk2_disabled_seen)
                clk1_en <= 1'b1;
            else
                clk1_en <= clk1_en;
        end
    end
end

always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
        clk2_en <= 1'b0;
        clk2_disabled_tog <= 1'b0;
    end
    else begin
        // If the synchronized select requests switching away from clk2,
        // disable clk2 on this posedge and toggle the disabled handshake
        // so the other domain can see that clk2 has been turned off.
        if (sel_sync2_qq == 1'b0 && clk2_en == 1'b1) begin
            clk2_en <= 1'b0;
            clk2_disabled_tog <= ~clk2_disabled_tog;
        end else begin
            // Otherwise, enable clk2 only when select requests clk2 and
            // we've observed clk1's disabled toggle (i.e. clk1 has been
            // turned off and the toggle has synchronized into this domain).
            if (sel_sync2_qq == 1'b1 && clk1_disabled_sync_qq != clk1_disabled_seen) begin
                clk2_en <= 1'b1;
                clk1_disabled_seen <= clk1_disabled_sync_qq;
            end else
                clk2_en <= clk2_en;
        end
    end
end

// Simple two-flop synchronizers for 'sel' into each clock domain.
always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
        sel_sync1_q  <= 1'b0;
        sel_sync1_qq <= 1'b0;
        // initialize handshake syncs/seen copies so the selected domain can
        // enable immediately after reset release.
        clk2_disabled_sync_q <= 1'b0;
        clk2_disabled_sync_qq <= 1'b0;
        clk2_disabled_seen <= 1'b0;
    end else begin
        sel_sync1_q  <= sel;
        sel_sync1_qq <= sel_sync1_q;
        // synchronize the other domain's disabled toggle into clk1 domain
        clk2_disabled_sync_q <= clk2_disabled_tog;
        clk2_disabled_sync_qq <= clk2_disabled_sync_q;
    end
end

always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
        sel_sync2_q  <= 1'b0;
        sel_sync2_qq <= 1'b0;
        clk1_disabled_sync_q <= 1'b0;
        clk1_disabled_sync_qq <= 1'b0;
        clk1_disabled_seen <= 1'b0;
    end else begin
        sel_sync2_q  <= sel;
        sel_sync2_qq <= sel_sync2_q;
        // synchronize the other domain's disabled toggle into clk2 domain
        clk1_disabled_sync_q <= clk1_disabled_tog;
        clk1_disabled_sync_qq <= clk1_disabled_sync_q;
    end
end

// Glitch-free output: gated clocks ORed. When both enables are 0, clkout is low.
// Use the synchronized selects in each domain to avoid metastability.
assign clkout = (clk1 & clk1_en) | (clk2 & clk2_en);

endmodule
