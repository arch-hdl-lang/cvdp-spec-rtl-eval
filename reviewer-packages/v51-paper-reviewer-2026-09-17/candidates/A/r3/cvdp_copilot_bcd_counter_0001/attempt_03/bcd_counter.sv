//! ---
//! spec_md: doc/specs/bcd_counter.md
//! tags: [bcd, clock, rtc]
//! refs:
//!   - "CVDP: cvdp_copilot_bcd_counter_0001"
//! ---
//!
//! 24-hour BCD clock counter. Counts from 00:00:00 to 23:59:59 and rolls to 00:00:00.
/// 24-hour BCD clock top-level module.
///
/// Implements seconds, minutes, and hours as independent BCD digit counters
/// with an asynchronous active-high reset. Outputs are 4-bit BCD digits.
module bcd_counter (
  input logic clk,
  input logic rst,
  output logic [3:0] ms_hr,
  output logic [3:0] ls_hr,
  output logic [3:0] ms_min,
  output logic [3:0] ls_min,
  output logic [3:0] ms_sec,
  output logic [3:0] ls_sec
);

  logic [9:0] hr_bin;
  logic [9:0] hr_next;
  logic [3:0] new_ms_hr;
  logic [5:0] hr6;
  logic [3:0] new_ls_hr;
  // BCD digit outputs (tens and units for hr/min/sec). Combinational outputs
  // driven directly from internal registers so external observers see the
  // current clock value without an extra cycle of latency.
  // Internal registers holding the current BCD digits (as 4-bit values).
  // Each register has an async active-high reset to 0.
  logic [3:0] ls_sec_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_hr_r;
  // Combinational helpers for hour increment: compute binary hour and next value.
  // Use full-width (non-wrapping) arithmetic so 2 * 10 -> 20 (no modulo wrap).
  assign hr_bin = ms_hr_r * 10 + ls_hr_r;
  assign hr_next = hr_bin == 23 ? 0 : hr_bin + 1;
  // Determine new tens-digit from hr_next.
  assign new_ms_hr = hr_next >= 20 ? 2 : hr_next >= 10 ? 1 : 0;
  assign hr6 = 6'(hr_next);
  assign new_ls_hr = hr6 >= 20 ? 4'(hr6 - 20) : hr6 >= 10 ? 4'(hr6 - 10) : 4'(hr6);
  // Use the module clock as default for sequential blocks.
  // Synchronous updates; registers have async-high reset via their reset clauses
  // so no explicit `if rst` outer branch is needed (compiler generates reset guard).
  // Increment seconds units; on carry, propagate to tens and minutes/hours.
  // Increment minutes units; carry to minutes tens and then hours.
  // Minute rollover -> increment hour (use precomputed new_ms_hr/new_ls_hr).
  // Drive combinational outputs from internal BCD registers so external
  // observers see the updated register values immediately after the clock edge.
  assign ms_hr = ms_hr_r;
  assign ls_hr = ls_hr_r;
  assign ms_min = ms_min_r;
  assign ls_min = ls_min_r;
  assign ms_sec = ms_sec_r;
  assign ls_sec = ls_sec_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr_r <= 0;
      ls_min_r <= 0;
      ls_sec_r <= 0;
      ms_hr_r <= 0;
      ms_min_r <= 0;
      ms_sec_r <= 0;
    end else begin
      if (ls_sec_r != 9) begin
        ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
      end else begin
        ls_sec_r <= 0;
        if (ms_sec_r != 5) begin
          ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
        end else begin
          ms_sec_r <= 0;
          if (ls_min_r != 9) begin
            ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
          end else begin
            ls_min_r <= 0;
            if (ms_min_r != 5) begin
              ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
            end else begin
              ms_min_r <= 0;
              ms_hr_r <= new_ms_hr;
              ls_hr_r <= new_ls_hr;
            end
          end
        end
      end
    end
  end

endmodule

