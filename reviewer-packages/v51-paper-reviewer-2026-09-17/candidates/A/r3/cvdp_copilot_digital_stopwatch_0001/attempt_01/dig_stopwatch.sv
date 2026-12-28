//! ---
//! spec_md: doc/specs/dig_stopwatch.md
//! tags: [stopwatch, clock-divider, counters]
//! refs: []
//! ---
//!
//! Digital stopwatch: counts seconds/minutes and sets an hour flag when one hour elapses.
//! Produces a one-clock-cycle pulse once per second derived from the input clock frequency
//! parameter CLK_FREQ. Async active-high reset; start_stop gates counting while preserving
//! partial progress of the internal divider.
/// Digital stopwatch module. Counts 0..59 seconds, 0..59 minutes and sets hour=1 after one hour.
module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int DIV = CLK_FREQ,
  localparam int CNT_W = $clog2(DIV + 1)
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  logic [CNT_W-1:0] DIV_MAX;
  //! Implementation notes:
  //! - Internal cycle counter counts up to CLK_FREQ-1 when running; a single-cycle pulse
  //!   is generated when the counter wraps, and counters update on that event.
  //! - When hour becomes 1 the stopwatch holds at 1 hour, 0 minutes, 0 seconds until reset.
  //! - Pausing (start_stop low) freezes the divider and time counters so partial progress resumes.
  assign DIV_MAX = CNT_W'(DIV - 1);
  logic [CNT_W-1:0] div_count;
  logic [5:0] sec_r;
  logic [5:0] min_r;
  logic hour_r;
  logic running;
  // sample control input and drive divider/counters
  // sample run/stop control every clock; this preserves paused partial divider state
  // only advance divider while running and not yet reached hour
  // once hour is reached hold all time at 1:00:00
  // keep value
  // no change
  // one-second event: increment time
  // paused: hold divider and counters (partial progress preserved)
  // output bindings
  assign seconds = sec_r;
  assign minutes = min_r;
  assign hour = hour_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      div_count <= 0;
      hour_r <= 1'b0;
      min_r <= 0;
      running <= 1'b0;
      sec_r <= 0;
    end else begin
      running <= start_stop;
      if (hour_r) begin
        div_count <= div_count;
        sec_r <= 0;
        min_r <= 0;
        running <= running;
      end else if (running) begin
        if (div_count == DIV_MAX) begin
          div_count <= 0;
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
        end else begin
          div_count <= (CNT_W > 1 ? CNT_W : 1)'(div_count + 1);
        end
      end else begin
        div_count <= div_count;
        sec_r <= sec_r;
        min_r <= min_r;
        hour_r <= hour_r;
      end
    end
  end

endmodule

