//! ---
//! spec_md: doc/specs/clock_divider.md
//! tags: [clocking, divider, sync]
//! refs: []
//! ---
//!
//! Simple selectable clock divider: divides input clock by 2, 4, or 8 per sel.
/// clock_divider
///
/// Selectable clock divider. sel chooses divide-by-2/4/8; out-of-range sel holds output low.
module clock_divider (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  logic sel_is_2;
  logic sel_is_4;
  logic sel_is_8;
  logic sel_valid;
  logic [2:0] half;
  // internal counter wide enough for divide-by-8 half-period (4)
  logic [2:0] count_r;
  logic out_r;
  // decode sel (valid values: 0->/2, 1->/4, 2->/8)
  assign sel_is_2 = sel == 0;
  assign sel_is_4 = sel == 1;
  assign sel_is_8 = sel == 2;
  assign sel_valid = sel_is_2 || sel_is_4 || sel_is_8;
  // half-period in cycles: 1,2,4
  assign half = sel_is_2 ? 1 : sel_is_4 ? 2 : 4;
  // expose registered output
  assign clk_out = out_r;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      count_r <= 0;
      out_r <= 0;
    end else begin
      if (!sel_valid) begin
        // hold low when selection invalid
        count_r <= 0;
        out_r <= 0;
      end else if (count_r == (3 > 1 ? 3 : 1)'(half - 1)) begin
        // increment and toggle when counter reaches half-1
        count_r <= 0;
        out_r <= !out_r;
      end else begin
        count_r <= (3 > 1 ? 3 : 1)'(count_r + 1);
      end
    end
  end

endmodule

