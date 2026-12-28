//! ---
//! spec_md: doc/specs/bcd_counter.md
//! tags: [bcd, clock, rtc]
//! refs:
//!   - "CVDP: cvdp_copilot_bcd_counter_0001"
//! ---
//! 24-hour BCD clock: counts from 00:00:00 to 23:59:59 and wraps to 00:00:00.
/// 24-hour BCD clock top-level module.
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

  //! Uses BCD digit counters; reset is active-high asynchronous. Outputs are 4-bit BCD digits.
  //! BCD counting semantics: ls_sec 0-9, ms_sec 0-5; ls_min 0-9, ms_min 0-5; hours 00..23.
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      ls_hr <= 0;
      ls_min <= 0;
      ls_sec <= 0;
      ms_hr <= 0;
      ms_min <= 0;
      ms_sec <= 0;
    end else begin
      // increment seconds units
      if (ls_sec != 9) begin
        ls_sec <= (4 > 1 ? 4 : 1)'(ls_sec + 1);
      end else begin
        ls_sec <= 0;
        // increment seconds tens
        if (ms_sec != 5) begin
          ms_sec <= (4 > 1 ? 4 : 1)'(ms_sec + 1);
        end else begin
          ms_sec <= 0;
          // increment minutes units
          if (ls_min != 9) begin
            ls_min <= (4 > 1 ? 4 : 1)'(ls_min + 1);
          end else begin
            ls_min <= 0;
            // increment minutes tens
            if (ms_min != 5) begin
              ms_min <= (4 > 1 ? 4 : 1)'(ms_min + 1);
            end else begin
              ms_min <= 0;
              // increment hours with 24-hour wrap
              if (ms_hr == 2) begin
                if (ls_hr != 3) begin
                  ls_hr <= (4 > 1 ? 4 : 1)'(ls_hr + 1);
                end else begin
                  // 23 -> 00
                  ls_hr <= 0;
                  ms_hr <= 0;
                end
              end else if (ls_hr != 9) begin
                ls_hr <= (4 > 1 ? 4 : 1)'(ls_hr + 1);
              end else begin
                ls_hr <= 0;
                ms_hr <= (4 > 1 ? 4 : 1)'(ms_hr + 1);
              end
            end
          end
        end
      end
    end
  end

endmodule

