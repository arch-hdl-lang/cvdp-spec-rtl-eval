/// BCD 24-hour clock: hours:minutes:seconds as six 4-bit BCD digits.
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

  // BCD digit registers with asynchronous active-high reset -> 0
  logic [3:0] ms_hr_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_sec_r;
  // Outputs reflect the current register values (combinational)
  assign ms_hr = ms_hr_r;
  assign ls_hr = ls_hr_r;
  assign ms_min = ms_min_r;
  assign ls_min = ls_min_r;
  assign ms_sec = ms_sec_r;
  assign ls_sec = ls_sec_r;
  // Increment logic on each rising clock edge
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr_r <= 0;
      ls_min_r <= 0;
      ls_sec_r <= 0;
      ms_hr_r <= 0;
      ms_min_r <= 0;
      ms_sec_r <= 0;
    end else begin
      // Seconds units
      if (ls_sec_r != 9) begin
        ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
      end else if (ms_sec_r != 5) begin
        ls_sec_r <= 0;
        ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
      end else begin
        // seconds roll over from 59 -> 00 and increment minutes
        ls_sec_r <= 0;
        ms_sec_r <= 0;
        // Minutes units
        if (ls_min_r != 9) begin
          ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
        end else if (ms_min_r != 5) begin
          ls_min_r <= 0;
          ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
        end else begin
          // minutes roll over from 59 -> 00 and increment hours
          ls_min_r <= 0;
          ms_min_r <= 0;
          // Hour increment with 24-hour wrap (00..23)
          if (ms_hr_r == 2) begin
            // when tens-of-hour is 2, units max at 3
            if (ls_hr_r == 3) begin
              // 23 -> 00
              ms_hr_r <= 0;
              ls_hr_r <= 0;
            end else begin
              // 20..22 -> increment units
              ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
            end
          end else if (ls_hr_r != 9) begin
            // tens-of-hour is 0 or 1: units roll at 9
            ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
          end else begin
            ls_hr_r <= 0;
            ms_hr_r <= (4 > 1 ? 4 : 1)'(ms_hr_r + 1);
          end
        end
      end
    end
  end

endmodule

