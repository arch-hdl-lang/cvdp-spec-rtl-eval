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

always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n)
        clk1_en <= 1'b0;
    else begin
        // enable clk1 only when the synchronized select requests clk1 and
        // the other domain's enable is not currently asserted. Reading the
        // other-domain enable asynchronously here avoids overlapping
        // enables which can produce short pulses on clkout.
        if (sel_sync1_qq == 1'b0 && !clk2_en)
            clk1_en <= 1'b1; // enable clk1 when sel requests it (sampled)
        else
            clk1_en <= 1'b0; // disable when sel requests the other clock
    end
end

always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n)
        clk2_en <= 1'b0;
    else begin
        // symmetric mutual-exclusion: only enable clk2 when sel requests
        // it and clk1_en is not asserted. This reduces the chance of both
        // enables being 1 simultaneously and creating glitches.
        if (sel_sync2_qq == 1'b1 && !clk1_en)
            clk2_en <= 1'b1; // enable clk2 when sel requests it (sampled)
        else
            clk2_en <= 1'b0; // disable when sel requests the other clock
    end
end

// Simple two-flop synchronizers for 'sel' into each clock domain.
always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
        sel_sync1_q  <= 1'b0;
        sel_sync1_qq <= 1'b0;
    end else begin
        sel_sync1_q  <= sel;
        sel_sync1_qq <= sel_sync1_q;
    end
end

always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
        sel_sync2_q  <= 1'b0;
        sel_sync2_qq <= 1'b0;
    end else begin
        sel_sync2_q  <= sel;
        sel_sync2_qq <= sel_sync2_q;
    end
end

// Glitch-free output: gated clocks ORed. When both enables are 0, clkout is low.
// Use the synchronized selects in each domain to avoid metastability.
assign clkout = (clk1 & clk1_en) | (clk2 & clk2_en);

endmodule
