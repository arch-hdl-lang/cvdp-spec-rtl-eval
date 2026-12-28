//! ---
//! spec_md: doc/specs/ttc_counter_lite.md
//! tags: [ttc, timer, axi-lite, interrupt]
//! ---
//!
//! Lightweight TTC (timer/counter) with a simple AXI-Lite register interface.
//! Provides a 32-bit count register, match/reload registers, control bits
//! (enable, interval mode, interrupt enable), and a writable status register
//! to clear interrupts.
/// Lightweight TTC counter with AXI-Lite register-based control and status.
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

  logic enable;
  logic interval_mode;
  logic interrupt_enable;
  // Clock and reset
  // Top-level reset must be named `reset` for the testbench.
  // AXI-lite style simple register interface
  // -- Registers (all reset to zero) --
  logic [31:0] count_r;
  logic [31:0] match_value_r;
  logic [31:0] reload_value_r;
  logic [31:0] control_r;
  // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
  logic interrupt_r;
  // Convenience views of control bits (combinational)
  assign enable = control_r[0];
  assign interval_mode = control_r[1];
  assign interrupt_enable = control_r[2];
  // Default clock domain for sequential logic in this module
  // Counter update and interrupt set (do this before honoring writes so
  // a software write to the status register can clear the interrupt
  // and take precedence).
  // Match occurred
  // reload in interval mode
  // hold at match value in non-interval mode
  // increment (wrapping arithmetic)
  // Interrupt set on match when enabled
  // Register writes (write-side handled after counter/update so that
  // writes to the status register can clear interrupts reliably).
  // Status write (addr 4) clears interrupt on any write value
  // Note: When timer is disabled (enable==0) counter holds its value.
  // Read logic (combinational). When axi_read_en is low, return 0.
  logic [31:0] read_data;
  // Drive outputs
  assign axi_rdata = read_data;
  assign interrupt = interrupt_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      control_r <= 0;
      count_r <= 0;
      interrupt_r <= 1'b0;
      match_value_r <= 0;
      reload_value_r <= 0;
    end else begin
      if (enable) begin
        if (count_r == match_value_r) begin
          if (interval_mode) begin
            count_r <= reload_value_r;
          end else begin
            count_r <= count_r;
          end
        end else begin
          count_r <= (32 > 1 ? 32 : 1)'(count_r + 1);
        end
        if (count_r == match_value_r && interrupt_enable) begin
          interrupt_r <= 1'b1;
        end
      end
      if (axi_write_en) begin
        if (axi_addr == 4) begin
          interrupt_r <= 1'b0;
        end else if (axi_addr == 1) begin
          match_value_r <= axi_wdata;
        end else if (axi_addr == 2) begin
          reload_value_r <= axi_wdata;
        end else if (axi_addr == 3) begin
          control_r <= axi_wdata;
        end
      end
    end
  end
  always_comb begin
    if (axi_read_en) begin
      if (axi_addr == 0) begin
        read_data = count_r;
      end else if (axi_addr == 1) begin
        read_data = match_value_r;
      end else if (axi_addr == 2) begin
        read_data = reload_value_r;
      end else if (axi_addr == 3) begin
        read_data = control_r;
      end else if (axi_addr == 4) begin
        read_data = interrupt_r ? 1 : 0;
      end else begin
        read_data = 0;
      end
    end else begin
      read_data = 0;
    end
  end

endmodule

