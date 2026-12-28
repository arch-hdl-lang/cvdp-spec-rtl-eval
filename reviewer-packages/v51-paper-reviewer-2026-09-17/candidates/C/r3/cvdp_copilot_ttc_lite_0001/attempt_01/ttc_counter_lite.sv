// verilator lint_off SYMRSVDWORD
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

  // Registers (lower 16 bits used for counter/registers)
  logic [15:0] count_r;
  logic [15:0] match_value_r;
  logic [15:0] reload_value_r;
  // Control bits
  logic enable_r;
  logic interval_r;
  logic irq_enable_r;
  // Status / event flags
  logic irq_r;
  // sticky interrupt flag; cleared by write to status
  // dummy wire to consume upper bits of axi_wdata (silence lint warnings)
  logic [15:0] _unused_hi;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
      enable_r <= 0;
      interval_r <= 0;
      irq_enable_r <= 0;
      irq_r <= 0;
      match_value_r <= 0;
      reload_value_r <= 0;
    end else begin
      // AXI-Lite write sampling (synchronous write)
      if (axi_write_en) begin
        if (axi_addr == 1) begin
          match_value_r <= axi_wdata[15:0];
        end else if (axi_addr == 2) begin
          reload_value_r <= axi_wdata[15:0];
        end else if (axi_addr == 3) begin
          // Control register: [2]=irq_enable, [1]=interval_mode, [0]=enable
          enable_r <= axi_wdata[0];
          interval_r <= axi_wdata[1];
          irq_enable_r <= axi_wdata[2];
        end else if (axi_addr == 4) begin
          // Writing the status register clears the interrupt
          irq_r <= 0;
        end
      end
      // Match detection (based on current count)
      // One-cycle match pulse (not exposed externally)
      // (no dedicated register required beyond irq handling)
      // Sticky interrupt: set on match when interrupts enabled
      if (count_r == match_value_r && irq_enable_r) begin
        irq_r <= 1;
      end
      // Counter update behavior
      if (enable_r) begin
        if (count_r == match_value_r) begin
          if (interval_r) begin
            // interval mode: reload on match
            count_r <= reload_value_r;
          end else begin
            // non-interval: hold at match value
            count_r <= count_r;
          end
        end else begin
          // count up when enabled and not at match
          count_r <= (16 > 1 ? 16 : 1)'(count_r + 1);
        end
      end
    end
  end
  // Read path and outputs (combinational)
  always_comb begin
    // silence unused upper write-data bits for lint tools
    _unused_hi = axi_wdata[31:16];
    // interrupt output reflects the sticky interrupt flag
    interrupt = irq_r;
    // AXI read: present register data when read enable asserted
    if (axi_read_en) begin
      if (axi_addr == 0) begin
        // Count register (lower 16 bits valid)
        axi_rdata = 32'($unsigned(count_r));
      end else if (axi_addr == 1) begin
        axi_rdata = 32'($unsigned(match_value_r));
      end else if (axi_addr == 2) begin
        axi_rdata = 32'($unsigned(reload_value_r));
      end else if (axi_addr == 3) begin
        // Control register: [2]=irq_enable, [1]=interval, [0]=enable
        axi_rdata = {29'd0, irq_enable_r, interval_r, enable_r};
      end else if (axi_addr == 4) begin
        // Status register: bit0 = interrupt asserted
        axi_rdata = 32'($unsigned(irq_r));
      end else begin
        axi_rdata = 0;
      end
    end else begin
      axi_rdata = 0;
    end
  end

endmodule

// verilator lint_on SYMRSVDWORD
