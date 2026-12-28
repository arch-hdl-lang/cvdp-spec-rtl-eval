/// Clock divider: divides input clock by 2, 4, or 8 per `sel`.
/// - sel = 2'b00 -> divide by 2
/// - sel = 2'b01 -> divide by 4
/// - sel = 2'b10 -> divide by 8
/// - other sel -> clk_out held low
module clock_divider (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  // Registered state: 3-bit counter (max count for /8) and output register.
  logic [2:0] cnt_r;
  logic clk_out_r;
  // Period encoding: 1 => toggle every 1 cycle (divide by 2),
  // 2 => toggle every 2 cycles (divide by 4), 4 => toggle every 4 cycles (divide by 8).
  logic [2:0] period;
  // invalid selection -> hold low
  // Expose registered output as the module output (same-cycle visibility of reg).
  assign clk_out = clk_out_r;
  always_comb begin
    unique case (sel)
      0: begin
        period = 1;
      end
      1: begin
        period = 2;
      end
      2: begin
        period = 4;
      end
      default: begin
        period = 0;
      end
    endcase
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      clk_out_r <= 0;
      cnt_r <= 0;
    end else begin
      // When period==0 (invalid sel) hold output low and keep counter cleared.
      if (period == 0) begin
        cnt_r <= 0;
        clk_out_r <= 1'b0;
      end else if (cnt_r == ($bits(period) > 1 ? $bits(period) : 1)'(period - 1)) begin
        cnt_r <= 0;
        clk_out_r <= !clk_out_r;
      end else begin
        // toggle
        cnt_r <= (3 > 1 ? 3 : 1)'(cnt_r + 1);
      end
    end
  end

endmodule

