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

always @(posedge clk1 or negedge rst_n) begin
    if (!rst_n)
        clk1_en <= 1'b0;
    else begin
        if (sel == 1'b0)
            clk1_en <= 1'b1; // enable clk1 when sel requests it
        else
            clk1_en <= 1'b0; // disable when sel requests the other clock
    end
end

always @(posedge clk2 or negedge rst_n) begin
    if (!rst_n)
        clk2_en <= 1'b0;
    else begin
        if (sel == 1'b1)
            clk2_en <= 1'b1; // enable clk2 when sel requests it
        else
            clk2_en <= 1'b0; // disable when sel requests the other clock
    end
end

// Glitch-free output: gated clocks ORed. When both enables are 0, clkout is low.
assign clkout = (clk1 & clk1_en) | (clk2 & clk2_en);

endmodule
