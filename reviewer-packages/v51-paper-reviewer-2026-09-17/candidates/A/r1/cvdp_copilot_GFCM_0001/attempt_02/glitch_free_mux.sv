//! ---
//! spec_md: doc/specs/glitch_free_mux.md
//! tags: [clocking, mux, glitch-free]
//! refs:
//!   - "Glitch-free clock switching: disable old clock on its edge, enable new on its edge"
//! ---
//!
//! Glitch-free clock mux that switches between clk1 and clk2 under sel control.
//! When rst_n is low the output clock is driven low. The switch protocol disables
//! the current clock on the first rising edge of that clock after sel changes,
//! then enables the target clock on the first rising edge of the target clock
//! after the current clock has been disabled. Sel is expected to be synchronous
//! to one of the input clocks; the design uses 2-stage synchronizers and a
//! simple handshake so switching is performed only at clock boundaries.
/// Glitch-free clock multiplexer.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic sel,
  input logic rst_n,
  output logic clkout
);

  // assumed synchronous to one source
  // Local enables for each source clock. Reset (async low) drives them 0 so
  // clkout is low during reset.
  logic clk1_en;
  logic clk2_en;
  // Two-stage synchronizers for `sel` into each clock domain
  logic sel1_d1;
  // sampled by clk1 domain
  logic sel1_d2;
  logic sel2_d1;
  // sampled by clk2 domain
  logic sel2_d2;
  // Two-stage synchronizers for remote enable signals into each domain
  logic clk2_en_s1;
  // clk2_en sampled in clk1 domain
  logic clk2_en_s2;
  logic clk1_en_s1;
  // clk1_en sampled in clk2 domain
  logic clk1_en_s2;
  // clk1 domain process: sample sel and remote enable, and perform per-domain
  // enable/disable decisions on clk1 rising edges.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 0;
      clk2_en_s1 <= 0;
      clk2_en_s2 <= 0;
      sel1_d1 <= 0;
      sel1_d2 <= 0;
    end else begin
      // synchronize inputs into this domain
      sel1_d1 <= sel;
      sel1_d2 <= sel1_d1;
      clk2_en_s1 <= clk2_en;
      clk2_en_s2 <= clk2_en_s1;
      // switching rules (performed on clk1 rising edge):
      // - If this domain is currently enabled and sel indicates the other clock,
      //   disable this domain on this rising edge (first edge after sel change).
      // - If this domain is disabled, sel indicates this domain, and the remote
      //   domain is observed disabled (via synchronized copy), enable here.
      if (sel1_d2 && clk1_en) begin
        // request to switch to clk2: disable clk1 at this clk1 edge
        clk1_en <= 1'b0;
      end else if (!sel1_d2 && !clk1_en && !clk2_en_s2) begin
        // sel wants clk1, it's currently off, and clk2 is observed off -> enable clk1
        clk1_en <= 1'b1;
      end
    end
  end
  // clk2 domain symmetric logic
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en_s1 <= 0;
      clk1_en_s2 <= 0;
      clk2_en <= 0;
      sel2_d1 <= 0;
      sel2_d2 <= 0;
    end else begin
      sel2_d1 <= sel;
      sel2_d2 <= sel2_d1;
      clk1_en_s1 <= clk1_en;
      clk1_en_s2 <= clk1_en_s1;
      if (!sel2_d2 && clk2_en) begin
        // request to switch to clk1: disable clk2 at this clk2 edge
        clk2_en <= 1'b0;
      end else if (sel2_d2 && !clk2_en && !clk1_en_s2) begin
        // sel wants clk2, it's currently off, and clk1 is observed off -> enable clk2
        clk2_en <= 1'b1;
      end
    end
  end
  // Combinational output: use a prioritized mux instead of a pure OR.
  // Priority-mux avoids a brief combinational overlap when both clocks can be
  // sampled high during a domain crossing. If clk1_en is active, forward clk1;
  // else if clk2_en is active, forward clk2; otherwise drive low.
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else if (clk1_en) begin
      clkout = clk1;
    end else if (clk2_en) begin
      clkout = clk2;
    end else begin
      clkout = 1'b0;
    end
  end

endmodule

