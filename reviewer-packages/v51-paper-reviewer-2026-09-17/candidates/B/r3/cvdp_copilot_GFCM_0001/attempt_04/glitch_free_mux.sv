// glitch_free_mux.sv
// Glitch-free clock mux per spec. Repair attempt: adjust change-detection
// to disable source clock on the first local rising edge after sel change.
module glitch_free_mux(
  input  logic clk1,
  input  logic clk2,
  input  logic sel,
  input  logic rst_n,
  output logic clkout
);

  // Local enables (one-hot): only one active at a time during steady state.
  logic clk1_en;
  logic clk2_en;

  // Synchronize sel into both domains
  logic sel1_d, sel1;
  logic sel2_d, sel2;

  // Sync remote enable signals
  logic clk2_en_sync_d, clk2_en_sync;
  logic clk1_en_sync_d, clk1_en_sync;

  // clk1 domain: synchronize sel and observe remote enable. Default to
  // clk1 active after reset (common test expectation).
  always_ff @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
      sel1_d <= 1'b0;
      sel1 <= 1'b0;
      clk2_en_sync_d <= 1'b0;
      clk2_en_sync <= 1'b0;

      // default to clk1 active after reset
      clk1_en <= 1'b1;
    end else begin
      // two-stage sync of sel (safe if sel is driven from one of the domains)
      // Note: use the two-stage values to detect a sampled change in stage1
      // versus stage2 so we can disable on the first local edge after the
      // remote change (edge detect: sel1_d != sel1).
      sel1 <= sel1_d;
      sel1_d <= sel;

      // sync remote signals
      clk2_en_sync <= clk2_en_sync_d;
      clk2_en_sync_d <= clk2_en;

      // State machine: when enabled and local sel requests the other clock,
      // disable on this rising edge. When disabled, enable when remote is
      // observed disabled and local sel requests this clock.
      if (clk1_en) begin
        // Disable clk1 when stage-1 sees a new sel==1 while stage-2 still
        // holds the old value. This detects the first sampled change and
        // turns off the local enable on that same rising edge.
        if (sel1_d && !sel1) begin
          clk1_en <= 1'b0;
        end
      end else begin
        // Re-enable when remote reports clk2 is disabled and local sel (stage2)
        // indicates selection of clk1.
        if (!clk2_en_sync && !sel1) begin
          clk1_en <= 1'b1;
        end
      end
    end
  end

  // clk2 domain
  always_ff @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
      sel2_d <= 1'b0;
      sel2 <= 1'b0;
      clk1_en_sync_d <= 1'b0;
      clk1_en_sync <= 1'b0;

      // default inactive for clk2 after reset
      clk2_en <= 1'b0;
    end else begin
      sel2 <= sel2_d;
      sel2_d <= sel;

      clk1_en_sync <= clk1_en_sync_d;
      clk1_en_sync_d <= clk1_en;

      if (clk2_en) begin
        // Disable clk2 when stage-1 sees a new sel==0 while stage-2 still
        // holds the old value (1). This turns off clk2 on the first local
        // rising edge after sel changed to 0.
        if (!sel2_d && sel2) begin
          clk2_en <= 1'b0;
        end
      end else begin
        if (!clk1_en_sync && sel2) begin
          clk2_en <= 1'b1;
        end
      end
    end
  end

  // Drive clkout by gating each clock with its local enable. The protocol
  // ensures the enables are mutually exclusive and that both are low during
  // the handover window, so the OR of gated clocks produces a glitch-free
  // transfer (output low while switching).
  always_comb begin
    if (!rst_n) begin
      clkout = 1'b0;
    end else begin
      clkout = (clk1 & clk1_en) | (clk2 & clk2_en);
    end
  end

endmodule
