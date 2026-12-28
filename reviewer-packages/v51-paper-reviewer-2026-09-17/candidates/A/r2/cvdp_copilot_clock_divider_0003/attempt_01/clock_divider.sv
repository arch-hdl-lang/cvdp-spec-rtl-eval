//! ---
//! spec_md: doc/specs/clock_divider.md
//! tags: [clocking, divider, sync]
//! refs: []
//! ---
//!
//! Selectable clock divider: divides input clock by 2, 4, or 8. Out-of-range sel holds output low.
/// Selectable clock divider module.
///
/// sel selects divide-by-2 (00), divide-by-4 (01), or divide-by-8 (10). Any other sel holds clk_out low.
module clock_divider (
  input logic clk,
  input logic rst_n,
  input logic [1:0] sel,
  output logic clk_out
);

  logic valid;
  logic [2:0] half;
  // internal counter: needs to count up to half-period - 1 (max half-period = 4 -> needs 3 bits)
  logic [2:0] cnt;
  // registered internal output; visible at clk_out after one cycle
  logic out_r;
  // combinational helpers
  assign valid = sel == 0 || sel == 1 || sel == 2;
  // half-period in clock cycles before toggling output: 1,2,4 for sel 00/01/10 respectively; 0 if invalid
  assign half = sel == 0 ? 1 : sel == 1 ? 2 : sel == 2 ? 4 : 0;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      cnt <= 0;
      out_r <= 0;
    end else begin
      if (valid) begin
        // when counter reaches half-1, toggle output and reset counter
        if (cnt == (3 > 1 ? 3 : 1)'(half - 1)) begin
          cnt <= 0;
          out_r <= !out_r;
        end else begin
          cnt <= (3 > 1 ? 3 : 1)'(cnt + 1);
        end
      end else begin
        // invalid sel: hold outputs low and clear counter
        cnt <= 0;
        out_r <= 1'b0;
      end
      // drive the exported registered output (one-cycle pipe)
    end
  end
  always_ff @(posedge clk) begin
    clk_out <= out_r;
  end

endmodule

