/// Digital stopwatch: counts seconds, minutes, and a single-hour flag.
/// - Parameter CLK_FREQ: input clock frequency in Hz (default 50_000_000)
/// - Generates a one-clock-cycle pulse once per second (when running) by
///   counting input clock cycles. The internal divider and counters freeze
///   when start_stop is low (pause) so partial-cycle progress is preserved.
module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int CNT_W = $clog2(CLK_FREQ + 1)
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  logic [CNT_W-1:0] max_tick;
  logic one_sec_event;
  // width to hold 0..CLK_FREQ-1 (ensure at least 1 bit when CLK_FREQ==1)
  // Internal state registers
  logic [CNT_W-1:0] tick_cnt;
  logic [5:0] seconds_r;
  logic [5:0] minutes_r;
  logic hour_r;
  // Expose registered counters as outputs (combinational view)
  assign seconds = seconds_r;
  assign minutes = minutes_r;
  assign hour = hour_r;
  // Default clock for sequential blocks
  // one_sec_event is a combinational view of the pre-update state sampled
  // at the clock edge; declare at module scope so it is usable inside seq.
  // max_tick is CLK_FREQ-1 resized to the divider width to avoid implicit
  // width-expansion in the generated SV equality.
  assign max_tick = CNT_W'(CLK_FREQ - 1);
  assign one_sec_event = tick_cnt == max_tick && start_stop && !hour_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      hour_r <= 0;
      minutes_r <= 0;
      seconds_r <= 0;
      tick_cnt <= 0;
    end else begin
      // Divider: advance only when running and hour not reached; freeze when paused
      if (one_sec_event) begin
        // wrap the divider after a full CLK_FREQ cycles
        tick_cnt <= 0;
      end else if (start_stop && !hour_r) begin
        tick_cnt <= (CNT_W > 1 ? CNT_W : 1)'(tick_cnt + 1);
      end else begin
        tick_cnt <= tick_cnt;
      end
      // hold when paused or after hour reached
      // Counters update on the one-second event. When hour becomes 1, freeze
      // at 1 hour, 0 minutes, 0 seconds until reset.
      if (one_sec_event) begin
        // increment seconds; carry into minutes at 60
        if (seconds_r == 59) begin
          seconds_r <= 0;
          // increment minutes; carry into hour at 60
          if (minutes_r == 59) begin
            minutes_r <= 0;
            hour_r <= 1;
          end else begin
            // reached one hour; latch hour and hold
            minutes_r <= (6 > 1 ? 6 : 1)'(minutes_r + 1);
          end
        end else begin
          seconds_r <= (6 > 1 ? 6 : 1)'(seconds_r + 1);
        end
      end else begin
        // no change to seconds/minutes/hour outside one-second events
        seconds_r <= seconds_r;
        minutes_r <= minutes_r;
        hour_r <= hour_r;
      end
    end
  end

endmodule

