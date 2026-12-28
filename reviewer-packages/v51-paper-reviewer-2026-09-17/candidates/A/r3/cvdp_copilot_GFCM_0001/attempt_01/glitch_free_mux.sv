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
  // Per-domain request flags (single-writer per domain) to request disabling the local clock
  // on the first local rising edge after a sel change sampled here.
  logic want2_req;
  // written only in clk1 domain
  logic want1_req;
  // written only in clk2 domain
  // Combinationally drive clkout from gated clocks; with the handshake above
  // this ensures the gates never overlap and transitions occur only on clock edges.
  assign clkout = clk1 & clk1_en || clk2 & clk2_en;
  // Logic clocked by clk1: detect sel changes sampled by clk1, disable/enable as needed.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 0;
      prev_sel1 <= 0;
      want2_req <= 0;
    end else begin
      // detect sel edge sampled in clk1 domain
      if (prev_sel1 == 0 && sel == 1) begin
        want2_req <= 1'b1;
      end
      // clear and prepare next-value of prev_sel1
      prev_sel1 <= sel;
      // If a request to switch to clk2 was seen in this domain, disable clk1 on this
      // rising edge (first rising after the sel change).
      if (want2_req && clk1_en) begin
        clk1_en <= 1'b0;
        want2_req <= 1'b0;
      end
      // If another domain asked us to enable clk1 (i.e. clk2 is disabled and sel==0),
      // do so on this rising edge. This check reads clk2_en (written in other domain)
      // but clk1_en is only written here, avoiding multiple-driver situations.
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
      want1_req <= 0;
    end else begin
      if (prev_sel2 == 1 && sel == 0) begin
        want1_req <= 1'b1;
      end
      prev_sel2 <= sel;
      if (want1_req && clk2_en) begin
        clk2_en <= 1'b0;
        want1_req <= 1'b0;
      end
      // To enable clk2: wait until clk1_en has been cleared (disabled) and sel==1.
      if (!clk2_en && !clk1_en && sel == 1) begin
        clk2_en <= 1'b1;
      end
    end
  end

endmodule

