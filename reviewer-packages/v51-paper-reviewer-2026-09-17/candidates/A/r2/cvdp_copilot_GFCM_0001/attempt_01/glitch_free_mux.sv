//! ---
//! spec_md: doc/specs/glitch_free_mux.md
//! tags: [clock-switch, glitch-free, sync]
//! refs:
//!   - "Glitch-free clock switching spec"
//! ---
//!
//! Glitch-free clock multiplexer that switches between clk1 and clk2 under sel.
/// Glitch-free clock switch.
///
/// Disables the currently active clock on its first positive edge after sel
/// toggles, then enables the requested clock on its first positive edge.
module glitch_free_mux (
  input logic clk1,
  input logic clk2,
  input logic [0:0] sel,
  input logic rst_n,
  output logic clkout
);

  logic clkout_comb;
  // Enable registers for each source. Active-high enables that let the
  // corresponding clock propagate to clkout. Both start disabled; after
  // reset release the chosen clock is enabled on its first rising edge.
  logic clk1_en;
  logic clk2_en;
  // Per-domain sampled view of sel to detect changes that occur between
  // domain edges. Each is updated on that domain's rising edge and used to
  // detect "sel changed since last edge" semantics required by the spec.
  logic [0:0] sel_s1;
  logic [0:0] sel_s2;
  // Combinational glitch-free output: when a source is enabled its clock
  // drives the output. When both disabled clkout stays low (and reset
  // forces low).
  assign clkout_comb = rst_n == 0 ? 0 : clk1 & clk1_en || clk2 & clk2_en;
  assign clkout = clkout_comb;
  // Handle events on clk1 domain.
  always_ff @(posedge clk1 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk1_en <= 0;
      sel_s1 <= 0;
    end else begin
      // If sel changed since the previous clk1 edge and clk1 currently
      // drives the output, disable clk1 on this edge (first edge after sel).
      if (sel != sel_s1) begin
        if (clk1_en == 1'b1 && sel == 1) begin
          clk1_en <= 1'b0;
        end
      end
      // If no source is enabled, enable the source that matches sel on its
      // first rising edge after reset.
      if (clk1_en == 1'b0 && clk2_en == 1'b0) begin
        if (sel == 0) begin
          clk1_en <= 1'b1;
        end
      end else if (clk2_en == 1'b0 && sel == 0) begin
        // If clk2 has been disabled (switch in progress) and sel now asks
        // for clk1, enable clk1 on this clk1 rising edge.
        clk1_en <= 1'b1;
      end
      // Update sampled sel for this domain.
      sel_s1 <= sel;
    end
  end
  // Handle events on clk2 domain.
  always_ff @(posedge clk2 or negedge rst_n) begin
    if ((!rst_n)) begin
      clk2_en <= 0;
      sel_s2 <= 0;
    end else begin
      if (sel != sel_s2) begin
        if (clk2_en == 1'b1 && sel == 0) begin
          clk2_en <= 1'b0;
        end
      end
      if (clk1_en == 1'b0 && clk2_en == 1'b0) begin
        if (sel == 1) begin
          clk2_en <= 1'b1;
        end
      end else if (clk1_en == 1'b0 && sel == 1) begin
        clk2_en <= 1'b1;
      end
      sel_s2 <= sel;
    end
  end

endmodule

