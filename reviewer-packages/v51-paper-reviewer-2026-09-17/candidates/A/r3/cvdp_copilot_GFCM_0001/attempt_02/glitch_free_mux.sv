//! ---
//! spec_md: doc/specs/glitch_free_mux.md
//! tags: [clocking, glitch-free, mux]
//! ---
//!
//! Glitch-free clock multiplexer switching between clk1 and clk2 per sel.
/// Glitch-free clock switch between clk1 and clk2.
///
/// Follows the protocol: when sel toggles, the currently-active clock is disabled
/// on its next rising edge; the target clock is enabled on its subsequent rising edge.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic rst_n,
  input logic [0:0] sel,
  output logic clkout
);

  // asynchronous active-low reset
  // select: 0 -> clk1, 1 -> clk2 (assumed synchronous to one of the clocks)
  // output clock; driven low during reset
  // Enables for each source clock. Reset clears both (clkout will be low).
  logic clk1_en;
  logic clk2_en;
  // Per-domain sampled previous sel value to detect sel edges in that domain.
  logic [0:0] prev_sel1;
  logic [0:0] prev_sel2;
  // Combinationally drive clkout from gated clocks; with the handshake above
  // this ensures the gates never overlap and transitions occur only on clock edges.
  assign clkout = clk1 & clk1_en || clk2 & clk2_en;
  // Logic clocked by clk1: detect sel changes sampled by clk1, disable/enable as needed.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 0;
      prev_sel1 <= 0;
    end else begin
      // detect sel edge sampled in clk1 domain and disable clk1 on this first rising
      if (prev_sel1 == 0 && sel == 1 && clk1_en) begin
        clk1_en <= 1'b0;
      end
      // clear and prepare next-value of prev_sel1
      prev_sel1 <= sel;
      // If both enables are clear and sel==0, enable clk1 on this rising edge.
      if (!clk1_en && !clk2_en && sel == 0) begin
        clk1_en <= 1'b1;
      end
    end
  end
  // Symmetric logic clocked by clk2
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk2_en <= 0;
      prev_sel2 <= 0;
    end else begin
      // detect sel edge sampled in clk2 domain and disable clk2 on this first rising
      if (prev_sel2 == 1 && sel == 0 && clk2_en) begin
        clk2_en <= 1'b0;
      end
      prev_sel2 <= sel;
      // To enable clk2: wait until clk1_en has been cleared (disabled) and sel==1.
      if (!clk2_en && !clk1_en && sel == 1) begin
        clk2_en <= 1'b1;
      end
    end
  end

endmodule

