/// Clock divider: divides input clock by 2, 4, or 8 based on sel.
/// - rst_n: active-low asynchronous reset (asserted low)
/// - sel: 2'b00 => /2, 2'b01 => /4, 2'b10 => /8; other values hold clk_out==0
module clock_divider #(
  parameter int COUNT_W = 2
) (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  logic sel_valid;
  logic [2:0] half_period_m1;
  // Counter width: need to count up to 4-1 == 3 => 2 bits
  // state registers
  logic [COUNT_W-1:0] count_r;
  logic clk_out_r;
  // valid selection check
  assign sel_valid = sel == 2'd0 || sel == 2'd1 || sel == 2'd2;
  // half-period (number of input cycles per output half-period):
  // sel 00 -> 1, sel 01 -> 2, sel 10 -> 4; otherwise 0 (invalid)
  logic [2:0] half_period;
  // invalid sel
  // one-cycle shorter threshold (half_period - 1) for compare convenience
  assign half_period_m1 = ($bits(half_period) > 1 ? $bits(half_period) : 1)'(half_period - 1);
  // if sel is invalid, hold outputs low per spec
  // compare with widened counter
  // export output
  assign clk_out = clk_out_r;
  always_comb begin
    unique case (sel)
      0: begin
        half_period = 1;
      end
      1: begin
        half_period = 2;
      end
      2: begin
        half_period = 4;
      end
      default: begin
        half_period = 0;
      end
    endcase
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      clk_out_r <= 0;
      count_r <= 0;
    end else begin
      if (!sel_valid) begin
        count_r <= 0;
        clk_out_r <= 0;
      end else if (3'($unsigned(count_r)) == half_period_m1) begin
        count_r <= 0;
        clk_out_r <= !clk_out_r;
      end else begin
        count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1);
      end
    end
  end

endmodule

