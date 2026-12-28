//! ---
//! spec_md: doc/specs/ttc_counter_lite.md
//! tags: [timer, axi_lite, interrupt]
//! ---
//!
//! Lightweight timer/counter with AXI-Lite register interface.
/// Lightweight timer/counter with AXI-Lite register-based control, interval mode,
/// reload, and interrupt status.
module ttc_counter_lite #(
  localparam int CNT_W = 16
) (
  input logic clk,
  input logic reset,
  input logic [3:0] axi_addr,
  input logic [31:0] axi_wdata,
  input logic axi_write_en,
  input logic axi_read_en,
  output logic [31:0] axi_rdata,
  output logic interrupt
);

  logic [2:0] ctrl_bits_small;
  logic [31:0] ctrl_bits;
  logic [31:0] read_data;
  //! Implements a minimal AXI-Lite mapped TTC (timer/counter) with
  //! - 16-bit internal counter (exposed in lower 16 bits of 32-bit registers)
  //! - Match, reload, control, and status registers
  //! - Interval mode (reload on match) and non-interval hold-on-match
  // Internal registers
  logic [CNT_W-1:0] count_r;
  logic [CNT_W-1:0] match_value_r;
  logic [CNT_W-1:0] reload_value_r;
  // Control bits
  logic ctrl_enable;
  logic ctrl_interval;
  logic ctrl_intr_en;
  // Latched interrupt status (set on match, cleared by writing status reg)
  logic interrupt_status;
  // Pack control bits into 32-bit read value using small-arithmetic then resize
  assign ctrl_bits_small = ((3 > $bits(3'(ctrl_interval ? 1 : 0) << 1) ? 3 : $bits(3'(ctrl_interval ? 1 : 0) << 1)) > $bits(3'(ctrl_intr_en ? 1 : 0) << 2) ? (3 > $bits(3'(ctrl_interval ? 1 : 0) << 1) ? 3 : $bits(3'(ctrl_interval ? 1 : 0) << 1)) : $bits(3'(ctrl_intr_en ? 1 : 0) << 2))'(((3 > $bits(3'(ctrl_interval ? 1 : 0) << 1) ? 3 : $bits(3'(ctrl_interval ? 1 : 0) << 1))'(3'(ctrl_enable ? 1 : 0) + (3'(ctrl_interval ? 1 : 0) << 1))) + (3'(ctrl_intr_en ? 1 : 0) << 2));
  assign ctrl_bits = 32'(ctrl_bits_small);
  // Read datapath (combinational)
  assign read_data = axi_addr == 0 ? 32'(count_r) : axi_addr == 1 ? 32'(match_value_r) : axi_addr == 2 ? 32'(reload_value_r) : axi_addr == 3 ? ctrl_bits : axi_addr == 4 ? 32'(interrupt_status ? 1 : 0) : 32'(0);
  assign axi_rdata = axi_read_en ? read_data : 32'(0);
  // Interrupt output: asserted when an interrupt is pending and interrupts are enabled
  assign interrupt = interrupt_status && ctrl_intr_en;
  // Sequential behavior: register writes and counter update
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
      ctrl_enable <= 1'b0;
      ctrl_interval <= 1'b0;
      ctrl_intr_en <= 1'b0;
      interrupt_status <= 1'b0;
      match_value_r <= 0;
      reload_value_r <= 0;
    end else begin
      // Handle AXI-lite writes (simple single-cycle write strobes)
      if (axi_write_en) begin
        // Write match value (addr 1)
        if (axi_addr == 1) begin
          match_value_r <= axi_wdata[15:0];
        end
        // Write reload value (addr 2)
        if (axi_addr == 2) begin
          reload_value_r <= axi_wdata[15:0];
        end
        // Write control register (addr 3)
        if (axi_addr == 3) begin
          // bit0: enable, bit1: interval_mode, bit2: interrupt_enable
          ctrl_enable <= axi_wdata[0] != 0;
          ctrl_interval <= axi_wdata[1] != 0;
          ctrl_intr_en <= axi_wdata[2] != 0;
        end
        // Write status register clears interrupt (addr 4)
        if (axi_addr == 4) begin
          interrupt_status <= 1'b0;
        end
      end
      // Counter update
      if (ctrl_enable) begin
        if (count_r == match_value_r) begin
          // match occurred
          interrupt_status <= 1'b1;
          if (ctrl_interval) begin
            count_r <= reload_value_r;
          end else begin
            // hold at match value (do not increment)
            count_r <= count_r;
          end
        end else begin
          // increment (modular)
          count_r <= CNT_W'(count_r + CNT_W'(1));
        end
      end
    end
  end

endmodule

