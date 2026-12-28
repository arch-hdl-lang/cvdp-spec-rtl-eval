//! ---
//! spec_md: doc/specs/ttc_counter_lite.md
//! tags: [ttc, timer, axi-lite, interrupt]
//! refs:
//!   - "cvdp_copilot_ttc_lite_0001"
//! ---
//!
//! Lightweight TTC (timer/counter) with an AXI-Lite register interface.
/// Lightweight timer/counter with AXI-Lite control, interval mode, reload, and interrupt status.
module ttc_counter_lite (
  input logic clk,
  input logic reset,
  input logic [3:0] axi_addr,
  input logic [31:0] axi_wdata,
  input logic axi_write_en,
  input logic axi_read_en,
  output logic [31:0] axi_rdata,
  output logic interrupt
);

  logic [15:0] count_lo;
  logic [15:0] match_lo;
  logic match_now;
  logic enabled;
  logic interval_mode;
  logic interrupt_enable;
  //! Simple AXI-Lite register map: count, match, reload, control, status.
  // --- Registers ---
  logic [31:0] count_r;
  logic [31:0] match_value_r;
  logic [31:0] reload_value_r;
  logic [31:0] control_r;
  // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
  logic [31:0] status_r;
  // bit0: interrupt status (sticky)
  logic match_flag_r;
  logic interrupt_r;
  // --- Combinational helpers ---
  assign count_lo = count_r[15:0];
  assign match_lo = match_value_r[15:0];
  assign match_now = count_lo == match_lo;
  assign enabled = control_r[0] == 1;
  assign interval_mode = control_r[1] == 1;
  assign interrupt_enable = control_r[2] == 1;
  // Read multiplex
  logic [31:0] read_data;
  // Drive read data only when read enable is asserted
  assign axi_rdata = axi_read_en ? read_data : 0;
  // Drive external interrupt port from internal register
  assign interrupt = interrupt_r;
  always_comb begin
    if (axi_addr == 0) begin
      read_data = count_r;
    end else if (axi_addr == 1) begin
      read_data = match_value_r;
    end else if (axi_addr == 2) begin
      read_data = reload_value_r;
    end else if (axi_addr == 3) begin
      read_data = control_r;
    end else if (axi_addr == 4) begin
      read_data = status_r;
    end else begin
      read_data = 0;
    end
  end
  // --- Sequential behavior ---
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      control_r <= 0;
      count_r <= 0;
      interrupt_r <= 1'b0;
      match_flag_r <= 1'b0;
      match_value_r <= 0;
      reload_value_r <= 0;
      status_r <= 0;
    end else begin
      if (reset) begin
        count_r <= 0;
        match_value_r <= 0;
        reload_value_r <= 0;
        control_r <= 0;
        status_r <= 0;
        match_flag_r <= 1'b0;
        interrupt_r <= 1'b0;
      end else begin
        // Handle register writes (synchronized on clk)
        if (axi_write_en) begin
          if (axi_addr == 1) begin
            match_value_r <= axi_wdata;
          end else if (axi_addr == 2) begin
            reload_value_r <= axi_wdata;
          end else if (axi_addr == 3) begin
            control_r <= axi_wdata;
          end else if (axi_addr == 4) begin
            // writing status clears the sticky interrupt
            status_r <= 0;
          end
        end
        // Counter operation
        if (enabled) begin
          if (match_now) begin
            match_flag_r <= 1'b1;
            // set sticky status bit 0
            status_r <= status_r | 1;
            if (interval_mode) begin
              // reload to configured reload value on match
              count_r <= reload_value_r;
            end else begin
              // hold at match value (do not increment)
              count_r <= count_r;
            end
          end else begin
            // normal increment (wrap) when enabled
            count_r <= (32 > 1 ? 32 : 1)'(count_r + 1);
          end
        end
        // Interrupt output updates: asserted when sticky status set and interrupts enabled
        interrupt_r <= (status_r & 1) != 0 && interrupt_enable;
      end
    end
  end

endmodule

