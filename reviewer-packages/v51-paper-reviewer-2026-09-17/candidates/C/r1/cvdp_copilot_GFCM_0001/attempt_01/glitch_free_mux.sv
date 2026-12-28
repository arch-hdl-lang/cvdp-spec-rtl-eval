// Glitch-free clock multiplexer: switch between clk1 and clk2 without glitches.
// Behavior: when sel=0 -> clk1 drives; sel=1 -> clk2 drives.
// sel is synchronous to one of the input clocks. rst_n is async active-low; when asserted (0) clkout is low.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic rst_n,
  input logic sel,
  output logic clkout
);

  // Local enables: only one clock enabled at a time. On reset default to clk1 enabled.
  logic clk1_en;
  logic clk2_en;
  // Sample sel in both domains to detect changes in each clock domain.
  logic sel1_r;
  logic sel2_r;
  // Sequence on clk1: capture sel; if sel indicates switch-away (sel==1) disable clk1 at
  // the first clk1 rising edge after the change. Also re-enable clk1 when the other
  // domain has already disabled and sel indicates clk1 should be active.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 1'b1;
      sel1_r <= 1'b0;
    end else begin
      sel1_r <= sel;
      // If currently driving and sel requests the other clock, disable here.
      if (sel1_r && clk1_en) begin
        clk1_en <= 1'b0;
      end else if (!clk1_en && !clk2_en && !sel1_r) begin
        // If both clocks are disabled and sel (as seen on clk1 domain) requests clk1,
        // enable clk1 on this clk1 edge. This ensures enable occurs only on a clock edge.
        clk1_en <= 1'b1;
      end
    end
  end
  // Sequence on clk2: symmetric behavior for clk2 domain.
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk2_en <= 1'b0;
      sel2_r <= 1'b0;
    end else begin
      sel2_r <= sel;
      if (!sel2_r && clk2_en) begin
        clk2_en <= 1'b0;
      end else if (!clk1_en && !clk2_en && sel2_r) begin
        clk2_en <= 1'b1;
      end
    end
  end
  // Combinational output: when reset asserted drive low; otherwise pass the enabled clock.
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else begin
      // Only one of clk1_en/clk2_en should be true; OR the gated clocks to form clkout.
      clkout = clk1 && clk1_en || clk2 && clk2_en;
    end
  end

endmodule

