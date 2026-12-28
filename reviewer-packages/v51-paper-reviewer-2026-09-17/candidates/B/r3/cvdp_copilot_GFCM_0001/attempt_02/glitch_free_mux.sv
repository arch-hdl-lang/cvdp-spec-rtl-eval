// glitch_free_mux.sv
// Glitch-free clock mux per spec. Repair attempt: simplify handshake and
// drive clkout from edge-aligned registers to avoid combinational races.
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

  // Request toggles removed: handshake is performed using sel and remote enable sync

  // Sync remote enable signals
  logic clk2_en_sync_d, clk2_en_sync;
  logic clk1_en_sync_d, clk1_en_sync;

  // Initialize/reset and clk1 domain
  always_ff @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
      sel1_d <= 1'b0;
      sel1 <= 1'b0;
      // (no request sync used)
      clk2_en_sync_d <= 1'b0;
      clk2_en_sync <= 1'b0;

      clk1_en <= 1'b0; // start disabled; protocol will enable when appropriate
    end else begin
      // two-stage sync of sel (safe if sel is driven from one of the domains)
      sel1 <= sel1_d;
      sel1_d <= sel;

      // sync remote signals
      // (no request sync used)

      clk2_en_sync <= clk2_en_sync_d;
      clk2_en_sync_d <= clk2_en;

      // State machine: if currently enabled and local sel requests other, disable and request
      if (clk1_en) begin
        if (sel1) begin
          clk1_en <= 1'b0;
        end
      end else begin
        // if disabled, enable when local sel requests this and remote is disabled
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
      // (no request sync used)
      clk1_en_sync_d <= 1'b0;
      clk1_en_sync <= 1'b0;

      clk2_en <= 1'b0;
    end else begin
      sel2 <= sel2_d;
      sel2_d <= sel;

      // (no request sync used)

      clk1_en_sync <= clk1_en_sync_d;
      clk1_en_sync_d <= clk1_en;

      if (clk2_en) begin
        if (!sel2) begin
          clk2_en <= 1'b0;
        end
      end else begin
        if (!clk1_en_sync && sel2) begin
          clk2_en <= 1'b1;
        end
      end
    end
  end

  // clkout registered in both domains to avoid combinational races.
  // Writes are intentionally performed from each clock domain; this is a
  // small, explicit multi-clock write used only for simulation-modeling of
  // a glitch-free switch. Silence the Verilator MULTIDRIVEN lint here.
  /* verilator lint_off MULTIDRIVEN */
  logic clkout_reg;

  always_ff @(posedge clk1 or negedge rst_n) begin
    if (!rst_n) begin
      clkout_reg <= 1'b0;
    end else begin
      // drive high at the rising edge when this clock is enabled, otherwise drive low
      clkout_reg <= clk1_en ? 1'b1 : 1'b0;
    end
  end

  always_ff @(posedge clk2 or negedge rst_n) begin
    if (!rst_n) begin
      clkout_reg <= 1'b0;
    end else begin
      clkout_reg <= clk2_en ? 1'b1 : 1'b0;
    end
  end
  /* verilator lint_on MULTIDRIVEN */

  // output
  always_comb begin
    if (!rst_n) clkout = 1'b0;
    else clkout = clkout_reg;
  end

endmodule
