//! ---
//! spec_md: doc/specs/dig_stopwatch.md
//! tags: [stopwatch, timebase, clock-divider]
//! refs: []
//! ---
//!
//! ARCH implementation of a simple digital stopwatch. Counts seconds and minutes
//! using an internal clock divider derived from CLK_FREQ. Stops at 1 hour and
//! holds 1h:00:00 until reset.
/// Digital stopwatch: counts seconds and minutes and raises `hour` after one hour.
module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int TICKS = CLK_FREQ,
  localparam int COUNT_W = $clog2(TICKS + 1)
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  //! Counts wall-clock seconds using an internal cycle counter derived from CLK_FREQ.
  // Parameter: input clock frequency in Hz (integer > 0)
  // Ports
  // Exposed counters: seconds (0-59), minutes (0-59), hour flag (1 when one hour elapsed)
  // Local constants: tick width to hold CLK_FREQ count
  // Internal registers
  logic [COUNT_W-1:0] tick_cnt;
  logic [5:0] sec_r;
  logic [5:0] min_r;
  logic hour_r;
  // Default sequential clock domain
  // asynchronous reset: clear all state
  // Only advance time when started and hour not yet reached
  // increment cycle counter; generate a 1-cycle-per-second event when it rolls
  // one-second event: advance seconds/minutes/hour
  // reached one hour: set hour flag and hold at 1:00:00
  // Drive outputs from registers (combinationally visible)
  assign seconds = sec_r;
  assign minutes = min_r;
  assign hour = hour_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      hour_r <= 1'b0;
      min_r <= 0;
      sec_r <= 0;
      tick_cnt <= 0;
    end else begin
      if (reset) begin
        tick_cnt <= 0;
        sec_r <= 0;
        min_r <= 0;
        hour_r <= 1'b0;
      end else if (start_stop && !hour_r) begin
        tick_cnt <= (COUNT_W > 1 ? COUNT_W : 1)'(tick_cnt + 1);
        if (tick_cnt == COUNT_W'(TICKS - 1)) begin
          tick_cnt <= 0;
          if (sec_r == 59) begin
            sec_r <= 0;
            if (min_r == 59) begin
              min_r <= 0;
              hour_r <= 1'b1;
            end else begin
              min_r <= (6 > 1 ? 6 : 1)'(min_r + 1);
            end
          end else begin
            sec_r <= (6 > 1 ? 6 : 1)'(sec_r + 1);
          end
        end
      end
    end
  end

endmodule

