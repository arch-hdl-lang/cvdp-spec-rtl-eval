// Digital stopwatch: counts seconds, minutes, and a one-hour flag.
// Async active-high reset. start_stop high runs, low pauses (holds
// counters and the internal cycle counter so partial progress is preserved).
module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int COUNT_W = $clog2(CLK_FREQ + 1)
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  logic [COUNT_W-1:0] TICKS_MAX;
  // ports
  // Local constants
  // Typed constant for the terminal divider value sized to the counter width
  assign TICKS_MAX = COUNT_W'(CLK_FREQ - 1);
  // Registers with asynchronous reset (active-high 'reset' port)
  logic [COUNT_W-1:0] cycle_count_r;
  logic [5:0] seconds_r;
  logic [5:0] minutes_r;
  logic hour_r;
  // Expose registered state on outputs (combinational view)
  assign seconds = seconds_r;
  assign minutes = minutes_r;
  assign hour = hour_r;
  // Default clock for sequential blocks
  // Sequencer: advance divider and time when running. When paused, hold
  // counters and the cycle counter so partial progress is preserved.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      cycle_count_r <= 0;
      hour_r <= 0;
      minutes_r <= 0;
      seconds_r <= 0;
    end else begin
      // If already at one hour, hold 1:00:00 until reset
      if (hour_r) begin
      end else if (start_stop) begin
        // no assignments -> retain all registers
        // running: advance divider toward one-second tick
        if (cycle_count_r == TICKS_MAX) begin
          // one-second event: reset divider and advance time
          cycle_count_r <= 0;
          if (seconds_r == 59) begin
            seconds_r <= 0;
            if (minutes_r == 59) begin
              minutes_r <= 0;
              hour_r <= 1;
            end else begin
              // latch hour and hold thereafter
              minutes_r <= (6 > 1 ? 6 : 1)'(minutes_r + 1);
            end
          end else begin
            seconds_r <= (6 > 1 ? 6 : 1)'(seconds_r + 1);
          end
        end else begin
          cycle_count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(cycle_count_r + 1);
        end
      end
      // paused: do nothing (retain cycle_count_r and time regs)
    end
  end

endmodule

