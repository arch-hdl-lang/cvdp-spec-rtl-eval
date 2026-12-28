//! ---
//! spec_md: doc/specs/dig_stopwatch.md
//! tags: [stopwatch, timebase, clock-divider]
//! ---
//!
//! Digital stopwatch: counts seconds and minutes and raises `hour` after one hour.
/// Digital stopwatch top-level module.
///
/// Counts wall-clock seconds using an internal cycle counter derived from CLK_FREQ.
module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int COUNT_W = $clog2(CLK_FREQ),
  localparam [COUNT_W-1:0] TICK_MAX = COUNT_W'(CLK_FREQ - 1)
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  // registers with asynchronous active-high reset
  logic [COUNT_W-1:0] cyc_r;
  logic [5:0] sec_r;
  logic [5:0] min_r;
  logic hour_r;
  // Export current counters as combinational outputs
  assign seconds = sec_r;
  assign minutes = min_r;
  assign hour = hour_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      cyc_r <= 0;
      hour_r <= 0;
      min_r <= 0;
      sec_r <= 0;
    end else begin
      // If hour has been reached, hold at 1:00:00 until reset
      if (hour_r) begin
        cyc_r <= cyc_r;
        // explicit hold (no-op)
        sec_r <= 0;
        min_r <= 0;
        hour_r <= 1;
      end else if (start_stop) begin
        // when paused (start_stop low) hold counters and partial progress
        if (cyc_r == TICK_MAX) begin
          cyc_r <= 0;
          if (sec_r == 59) begin
            sec_r <= 0;
            if (min_r == 59) begin
              min_r <= 0;
              hour_r <= 1;
            end else begin
              min_r <= (6 > 1 ? 6 : 1)'(min_r + 1);
            end
          end else begin
            sec_r <= (6 > 1 ? 6 : 1)'(sec_r + 1);
          end
        end else begin
          cyc_r <= (COUNT_W > 1 ? COUNT_W : 1)'(cyc_r + 1);
        end
      end else begin
        // paused: hold registers explicitly
        cyc_r <= cyc_r;
        sec_r <= sec_r;
        min_r <= min_r;
        hour_r <= hour_r;
      end
    end
  end

endmodule

