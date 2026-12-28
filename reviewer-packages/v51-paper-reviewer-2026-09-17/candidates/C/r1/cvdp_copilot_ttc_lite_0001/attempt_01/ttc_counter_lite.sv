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

  // Ports
  // Registers and state
  logic [31:0] count_r;
  logic [31:0] match_r;
  logic [31:0] reload_r;
  logic enable_r;
  logic interval_mode_r;
  logic interrupt_enable_r;
  logic interrupt_r;
  // sticky interrupt status
  logic [31:0] next_count;
  // Default clock domain for sequential blocks
  // Combinational next_count derivation
  assign next_count = (32 > 1 ? 32 : 1)'(count_r + 1);
  // Sequential logic: writes, counter, match detection, interrupt set/clear
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
      enable_r <= 0;
      interrupt_enable_r <= 0;
      interrupt_r <= 0;
      interval_mode_r <= 0;
      match_r <= 0;
      reload_r <= 0;
    end else begin
      // Handle register writes (synchronous write on clock edge)
      if (axi_write_en) begin
        if (axi_addr == 1) begin
          match_r <= axi_wdata;
        end else if (axi_addr == 2) begin
          reload_r <= axi_wdata;
        end else if (axi_addr == 3) begin
          enable_r <= axi_wdata[0];
          interval_mode_r <= axi_wdata[1];
          interrupt_enable_r <= axi_wdata[2];
        end else if (axi_addr == 4) begin
          interrupt_r <= 1'b0;
        end
      end
      // Counter update and match handling
      if (enable_r) begin
        // If not interval mode and already matching, hold at match value
        if (!interval_mode_r && count_r[15:0] == match_r[15:0]) begin
          count_r <= count_r;
        end else if (next_count[15:0] == match_r[15:0]) begin
          // explicit hold
          // increment (wrapping) and detect match on the incremented value
          // Match event: generate interrupt (if enabled) and handle reload/hold
          if (interrupt_enable_r) begin
            interrupt_r <= 1'b1;
          end
          if (interval_mode_r) begin
            // Reload to configured reload value
            count_r <= reload_r;
          end else begin
            // Non-interval: advance to match and then hold next cycle
            count_r <= next_count;
          end
        end else begin
          // No match: just update to incremented value
          count_r <= next_count;
        end
      end
    end
  end
  // Combinational readback for AXI reads
  always_comb begin
    // Default read data
    axi_rdata = 0;
    if (axi_read_en) begin
      unique case (axi_addr)
        0: begin
          // 0x0: Count Register (read current count; lower 16 bits are primary)
          axi_rdata = count_r;
        end
        1: begin
          // 0x1: Match Value Register
          axi_rdata = match_r;
        end
        2: begin
          // 0x2: Reload Value Register
          axi_rdata = reload_r;
        end
        3: begin
          // 0x3: Control Register [2]=interrupt_enable [1]=interval_mode [0]=enable
          axi_rdata = (interrupt_enable_r ? 1 << 2 : 0) | (interval_mode_r ? 1 << 1 : 0) | (enable_r ? 1 : 0);
        end
        4: begin
          // 0x4: Status Register: bit0 = interrupt status
          axi_rdata = interrupt_r ? 1 : 0;
        end
        default: begin
          axi_rdata = 0;
        end
      endcase
    end
  end
  // Output interrupt driven from sticky interrupt register
  assign interrupt = interrupt_r;

endmodule

