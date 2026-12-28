/// bcd_counter.arch
/// 24-hour BCD clock: ms_hr: UInt<4>, ls_hr: UInt<4>, ms_min, ls_min, ms_sec, ls_sec
/// Asynchronous active-high reset (rst) clears to 00:00:00.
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

  // registers for each BCD digit; default reset clears all to 0
  logic [3:0] ms_hr_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_sec_r;
  // drive outputs combinationally from the registers
  assign ms_hr = ms_hr_r;
  assign ls_hr = ls_hr_r;
  assign ms_min = ms_min_r;
  assign ls_min = ls_min_r;
  assign ms_sec = ms_sec_r;
  assign ls_sec = ls_sec_r;
  // increment logic on clock edge; register resets handled by reg reset clauses
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr_r <= 0;
      ls_min_r <= 0;
      ls_sec_r <= 0;
      ms_hr_r <= 0;
      ms_min_r <= 0;
      ms_sec_r <= 0;
    end else begin
      // seconds units/tens increment
      if (ls_sec_r < 9) begin
        ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
      end else if (ms_sec_r < 5) begin
        ls_sec_r <= 0;
        ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
      end else begin
        // seconds rollover 59 -> 00; increment minutes
        ls_sec_r <= 0;
        ms_sec_r <= 0;
        if (ls_min_r < 9) begin
          ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
        end else if (ms_min_r < 5) begin
          ls_min_r <= 0;
          ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
        end else begin
          // minutes rollover 59 -> 00; increment hours
          ls_min_r <= 0;
          ms_min_r <= 0;
          // hours: allow 00..23 then roll to 00
          if (ms_hr_r == 2 && ls_hr_r == 3) begin
            // 23 -> 00
            ms_hr_r <= 0;
            ls_hr_r <= 0;
          end else if (ls_hr_r < 9) begin
            ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
          end else begin
            // ls_hr == 9 -> carry to tens
            ls_hr_r <= 0;
            ms_hr_r <= (4 > 1 ? 4 : 1)'(ms_hr_r + 1);
          end
        end
      end
    end
  end

endmodule

