//! ---
//! spec_md: doc/specs/bcd_counter.md
//! tags: [bcd, clock, rtc]
//! refs:
//!   - "CVDP: bcd_counter spec"
//! ---
//!
//! 24-hour BCD clock top-level. Presents hours, minutes, and seconds as six
//! 4-bit BCD digits (ms_hr, ls_hr, ms_min, ls_min, ms_sec, ls_sec).
/// 24-hour BCD clock. Counts from 00:00:00 to 23:59:59 and rolls to 00:00:00.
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

  //! Simple synchronous digit counters using BCD ranges. Reset is active-high.
  // Outputs: each BCD digit is a 4-bit unsigned value (0..9 for units, 0..5 for tens of min/sec, 0..2 for tens of hour)
  // Internal registers mirror the visible digits; keep explicit regs so internal logic is clear.
  logic [3:0] ms_hr_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_sec_r;
  // Drive output ports from the registers (pipe_reg ports capture assigned values).
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr <= 0;
      ls_hr_r <= 0;
      ls_min <= 0;
      ls_min_r <= 0;
      ls_sec <= 0;
      ls_sec_r <= 0;
      ms_hr <= 0;
      ms_hr_r <= 0;
      ms_min <= 0;
      ms_min_r <= 0;
      ms_sec <= 0;
      ms_sec_r <= 0;
    end else begin
      // standard asynchronous reset handled by register declarations; still present explicit guard for clarity
      if (rst) begin
        ms_hr_r <= 0;
        ls_hr_r <= 0;
        ms_min_r <= 0;
        ls_min_r <= 0;
        ms_sec_r <= 0;
        ls_sec_r <= 0;
        ms_hr <= 0;
        ls_hr <= 0;
        ms_min <= 0;
        ls_min <= 0;
        ms_sec <= 0;
        ls_sec <= 0;
      end else begin
        // Increment seconds (ls_sec is units 0..9, ms_sec is tens 0..5)
        if (ls_sec_r != 9) begin
          ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
        end else begin
          ls_sec_r <= 0;
          if (ms_sec_r != 5) begin
            ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
          end else begin
            ms_sec_r <= 0;
            // Increment minutes (ls_min: 0..9, ms_min: 0..5)
            if (ls_min_r != 9) begin
              ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
            end else begin
              ls_min_r <= 0;
              if (ms_min_r != 5) begin
                ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
              end else begin
                ms_min_r <= 0;
                // Increment hours (ls_hr: 0..9 normally, ms_hr: 0..2 with ms_hr==2 limiting ls_hr to 0..3)
                if (ms_hr_r == 2 && ls_hr_r == 3) begin
                  // roll-over from 23 -> 00
                  ms_hr_r <= 0;
                  ls_hr_r <= 0;
                end else if (ls_hr_r != 9) begin
                  ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
                end else begin
                  ls_hr_r <= 0;
                  if (ms_hr_r == 2) begin
                    ms_hr_r <= 0;
                  end else begin
                    ms_hr_r <= (4 > 1 ? 4 : 1)'(ms_hr_r + 1);
                  end
                end
              end
            end
          end
        end
        // update outputs to reflect registers (pipe_reg ports take the assigned values)
        ms_hr <= ms_hr_r;
        ls_hr <= ls_hr_r;
        ms_min <= ms_min_r;
        ls_min <= ls_min_r;
        ms_sec <= ms_sec_r;
        ls_sec <= ls_sec_r;
      end
    end
  end

endmodule

