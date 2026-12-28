module ttc_counter_lite #(
  parameter int COUNTER_W = 16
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

  // Parameters
  // Ports (preserve exact interface names)
  // Internal registers and defaults
  logic [COUNTER_W-1:0] count_r;
  logic [COUNTER_W-1:0] match_r;
  logic [COUNTER_W-1:0] reload_r;
  // Control bits
  logic enable_r;
  logic interval_r;
  logic irq_en_r;
  // Match/interrupt status
  logic match_flag_r;
  // Combinational read data
  logic [31:0] read_data;
  // Combinational read logic
  always_comb begin
    // default read data is zero
    read_data = 0;
    if (axi_read_en) begin
      unique case (axi_addr)
        4'd0: begin
          read_data = 32'(count_r);
        end
        4'd1: begin
          read_data = 32'(match_r);
        end
        4'd2: begin
          read_data = 32'(reload_r);
        end
        4'd3: begin
          // control: bit0=enable, bit1=interval, bit2=irq enable
          read_data = {29'd0, irq_en_r, interval_r, enable_r};
        end
        4'd4: begin
          // status: bit0 = interrupt asserted
          read_data = {31'd0, match_flag_r && irq_en_r};
        end
        default: begin
          read_data = 0;
        end
      endcase
    end
    axi_rdata = read_data;
  end
  // Default clocked behaviour
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
      enable_r <= 0;
      interval_r <= 0;
      irq_en_r <= 0;
      match_flag_r <= 0;
      match_r <= 0;
      reload_r <= 0;
    end else begin
      // Writes:
      if (axi_write_en) begin
        if (axi_addr == 4'd1) begin
          // write match value (lower 16 bits)
          match_r <= COUNTER_W'(axi_wdata[15:0]);
        end else if (axi_addr == 4'd2) begin
          // write reload value (lower 16 bits)
          reload_r <= COUNTER_W'(axi_wdata[15:0]);
        end else if (axi_addr == 4'd3) begin
          // write control: bit0=enable, bit1=interval, bit2=irq enable
          enable_r <= axi_wdata[0];
          interval_r <= axi_wdata[1];
          irq_en_r <= axi_wdata[2];
        end else if (axi_addr == 4'd4) begin
          // write status: clear interrupt when written
          match_flag_r <= 1'b0;
        end
      end
      // Counter and match logic
      if (enable_r) begin
        if (count_r == match_r) begin
          // match event
          match_flag_r <= 1'b1;
          if (interval_r) begin
            count_r <= reload_r;
          end else begin
            // reload in interval mode
            count_r <= count_r;
          end
        end else begin
          // hold at match in non-interval mode
          // increment (wrapping)
          count_r <= (COUNTER_W > 1 ? COUNTER_W : 1)'(count_r + 1);
        end
      end else begin
        // timer disabled: hold
        count_r <= count_r;
      end
    end
  end
  // Interrupt output combinational: asserted when match_flag set AND interrupts enabled
  assign interrupt = match_flag_r && irq_en_r;

endmodule

