// BCD 24-hour clock: outputs are BCD digits for HH:MM:SS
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

  // clock and reset (async active-high)
  // BCD digit outputs (4 bits each)
  // registers with reset value 0 (asynchronous, active-high)
  logic [3:0] ms_hr_r;
  logic [3:0] ls_hr_r;
  logic [3:0] ms_min_r;
  logic [3:0] ls_min_r;
  logic [3:0] ms_sec_r;
  logic [3:0] ls_sec_r;
  // use the module's single clock as default for sequential blocks
  // sequential update: increment BCD seconds, minutes, hours with carry
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr_r <= 0;
      ls_min_r <= 0;
      ls_sec_r <= 0;
      ms_hr_r <= 0;
      ms_min_r <= 0;
      ms_sec_r <= 0;
    end else begin
      // increment least-significant second digit
      if (ls_sec_r == 9) begin
        ls_sec_r <= 0;
        // increment tens-of-seconds
        if (ms_sec_r == 5) begin
          ms_sec_r <= 0;
          // increment minutes (ls then ms)
          if (ls_min_r == 9) begin
            ls_min_r <= 0;
            if (ms_min_r == 5) begin
              ms_min_r <= 0;
              // increment hours (handle 24-hour wrap at 23 -> 00)
              if (ms_hr_r == 2) begin
                // when hour tens is 2, units max is 3
                if (ls_hr_r == 3) begin
                  // reached 23 -> wrap to 00
                  ms_hr_r <= 0;
                  ls_hr_r <= 0;
                end else begin
                  // safe increment units
                  ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
                end
              end else if (ls_hr_r == 9) begin
                // ms_hr is 0 or 1: units roll 0..9
                ls_hr_r <= 0;
                ms_hr_r <= (4 > 1 ? 4 : 1)'(ms_hr_r + 1);
              end else begin
                ls_hr_r <= (4 > 1 ? 4 : 1)'(ls_hr_r + 1);
              end
            end else begin
              ms_min_r <= (4 > 1 ? 4 : 1)'(ms_min_r + 1);
            end
          end else begin
            ls_min_r <= (4 > 1 ? 4 : 1)'(ls_min_r + 1);
          end
        end else begin
          ms_sec_r <= (4 > 1 ? 4 : 1)'(ms_sec_r + 1);
        end
      end else begin
        ls_sec_r <= (4 > 1 ? 4 : 1)'(ls_sec_r + 1);
      end
    end
  end
  // drive outputs combinationally from registers (zero-latency view of digits)
  assign ms_hr = ms_hr_r;
  assign ls_hr = ls_hr_r;
  assign ms_min = ms_min_r;
  assign ls_min = ls_min_r;
  assign ms_sec = ms_sec_r;
  assign ls_sec = ls_sec_r;

endmodule

