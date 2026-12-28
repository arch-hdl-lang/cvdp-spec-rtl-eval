// Clock divider: divides input clock by 2, 4, or 8 depending on sel.
// Behavior:
//  - sel==2'b00 -> divide by 2
//  - sel==2'b01 -> divide by 4
//  - sel==2'b10 -> divide by 8
//  - otherwise clk_out held low
module clock_divider #(
  localparam int MAX_TP = 4,
  localparam int COUNT_W = $clog2(MAX_TP)
) (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  logic valid;
  logic [2:0] toggle_period;
  logic [COUNT_W-1:0] cmp_val;
  // system clock
  // active-low asynchronous reset
  // selector
  // 1-cycle registered output
  // Counter width: need to count up to 3 (for divide-by-8 toggle every 4 cycles)
  // maximum toggle period (for /8 -> toggle every 4)
  // 2
  // default reset for regs
  logic [COUNT_W-1:0] count;
  // cycle counter
  logic clk_r;
  // internal divided clock state
  // combinational decode of sel → toggle period (1,2,4). invalid sel → 0
  assign valid = sel == 2'd0 || sel == 2'd1 || sel == 2'd2;
  assign toggle_period = sel == 2'd0 ? 1 : sel == 2'd1 ? 2 : sel == 2'd2 ? 4 : 0;
  // compare threshold used by the counter (toggle when count == cmp_val)
  assign cmp_val = COUNT_W'(toggle_period - 1);
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      clk_out <= 0;
      clk_r <= 0;
      count <= 0;
    end else begin
      if (!valid) begin
        // hold output low while sel is out-of-range
        count <= 0;
        clk_r <= 0;
      end else if (count == cmp_val) begin
        // toggle when counter reaches (toggle_period - 1)
        count <= 0;
        clk_r <= !clk_r;
      end else begin
        count <= (COUNT_W > 1 ? COUNT_W : 1)'(count + 1);
      end
      // drive registered output (1-cycle latency)
      clk_out <= clk_r;
    end
  end

endmodule

