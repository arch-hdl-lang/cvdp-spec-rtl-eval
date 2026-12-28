//! ---
//! spec_md: doc/specs/clock_divider.md
//! tags: [clocking, divider, sync]
//! refs: []
//! ---
//!
//! Selectable clock divider: divides the input clock by 2, 4, or 8 based on `sel`.
/// Clock divider module.
///
/// Produces a reduced-frequency clock on `clk_out` when `sel` is 00 (÷2), 01 (÷4),
/// or 10 (÷8). Any other `sel` holds `clk_out` low. Reset is active-low asynchronous.
module clock_divider (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  logic [2:0] half;
  //! Simple selectable divider; holds output low on invalid `sel` values.
  // 3-bit counter is enough for divide factors up to 8/2 = 4 (half-period <=4)
  logic [2:0] count_r;
  logic out_r;
  // half-period (number of input cycles between toggles)
  assign half = sel == 0 ? 1 : sel == 1 ? 2 : sel == 2 ? 4 : 0;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      clk_out <= 0;
      count_r <= 0;
      out_r <= 0;
    end else begin
      // Hold output low and clear counter when sel invalid
      if (half == 0) begin
        count_r <= 0;
        out_r <= 0;
      end else if (count_r == half - 1) begin
        count_r <= 0;
        out_r <= !out_r;
      end else begin
        count_r <= (3 > 1 ? 3 : 1)'(count_r + 1);
      end
      // Drive registered output (1-cycle pipe) from internal register
      clk_out <= out_r;
    end
  end

endmodule

