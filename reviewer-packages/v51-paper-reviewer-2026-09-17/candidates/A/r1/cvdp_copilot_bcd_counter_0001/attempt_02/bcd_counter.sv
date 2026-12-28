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
  // Internal registers hold the digit state and have the reset value.
  logic [3:0] ms_hr_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_sec_r;
  // Drive outputs combinationally from the registers so the visible ports reflect
  // the updated register values immediately after the clock edge.
  assign ms_hr = ms_hr_r;
  assign ls_hr = ls_hr_r;
  assign ms_min = ms_min_r;
  assign ls_min = ls_min_r;
  assign ms_sec = ms_sec_r;
  assign ls_sec = ls_sec_r;
  // Use the module clock for sequential logic.
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr_r <= 0;
      ls_min_r <= 0;
      ls_sec_r <= 0;
      ms_hr_r <= 0;
      ms_min_r <= 0;
      ms_sec_r <= 0;
    end else begin
      // Increment seconds; register resets are handled by the reset clauses above.
      if (ls_sec_r != 9) begin
        ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
      end else begin
        // ls_sec was 9 -> roll to 0 and increment tens of seconds
        ls_sec_r <= 0;
        if (ms_sec_r != 5) begin
          ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
        end else begin
          // seconds rolled from 59 -> 00; roll tens and units and increment minutes
          ms_sec_r <= 0;
          // Increment minutes
          if (ls_min_r != 9) begin
            ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
          end else begin
            ls_min_r <= 0;
            if (ms_min_r != 5) begin
              ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
            end else begin
              // minutes rolled from 59 -> 00; roll tens and units and increment hours
              ms_min_r <= 0;
              // Increment hours with 24-hour wrap (00..23)
              if (ms_hr_r == 2) begin
                // when ms_hr is 2, ls_hr range is 0..3
                if (ls_hr_r != 3) begin
                  ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
                end else begin
                  // roll from 23 -> 00
                  ls_hr_r <= 0;
                  ms_hr_r <= 0;
                end
              end else if (ls_hr_r != 9) begin
                // ms_hr is 0 or 1: units can count 0..9
                ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
              end else begin
                ls_hr_r <= 0;
                ms_hr_r <= (4 > 1 ? 4 : 1)'(ms_hr_r + 1);
              end
            end
          end
        end
      end
    end
  end

endmodule

