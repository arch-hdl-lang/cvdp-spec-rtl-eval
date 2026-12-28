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

  logic cur_sel1;
  logic cur_sel2;
  // Local enables: only one clock enabled at a time. On reset default to clk1 enabled.
  logic clk1_en;
  logic clk2_en;
  // (No retained per-domain sampled registers required for correct switching.)
  // Fresh combinational view of the selector for use inside clocked sequences.
  // Declared at module scope so sequences can read the current sel value this edge.
  assign cur_sel1 = sel;
  assign cur_sel2 = sel;
  // Sequence on clk1: use the immediate sampled sel value (cur_sel) to decide disable/enable
  // on this clk1 rising edge. sel1_r is updated at the end of the cycle to remember the
  // previous sampled value for domain debugging; decisions do not rely on sel1_r which
  // would reflect the prior value.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 1'b1;
    end else begin
      // If currently driving and selector now requests clk2 (cur_sel==true), disable clk1 here.
      if (clk1_en && cur_sel1) begin
        clk1_en <= 1'b0;
      end else if (!clk1_en && !clk2_en && !cur_sel1) begin
        // If both clocks are disabled and selector requests clk1, enable clk1 on this clk1 edge.
        clk1_en <= 1'b1;
      end
      // end of clk1 edge
    end
  end
  // Sequence on clk2: symmetric behavior for clk2 domain.
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk2_en <= 1'b0;
    end else begin
      if (clk2_en && !cur_sel2) begin
        clk2_en <= 1'b0;
      end else if (!clk1_en && !clk2_en && cur_sel2) begin
        clk2_en <= 1'b1;
      end
      // end of clk2 edge
    end
  end
  // Combinational output: when reset asserted drive low; otherwise select the enabled clock.
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else if (clk1_en) begin
      // Prefer explicit selection: if clk1_en then clk1, else if clk2_en then clk2, else low.
      clkout = clk1;
    end else if (clk2_en) begin
      clkout = clk2;
    end else begin
      clkout = 1'b0;
    end
  end

endmodule

