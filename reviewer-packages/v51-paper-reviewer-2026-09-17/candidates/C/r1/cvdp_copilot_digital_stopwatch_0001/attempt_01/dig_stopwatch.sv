module dig_stopwatch #(
  parameter int CLK_FREQ = 50000000,
  localparam int DIV_W = $clog2(CLK_FREQ + 1),
  localparam [DIV_W-1:0] DIV_TOP_V = DIV_W'(CLK_FREQ - 1),
  localparam [5:0] SEC_TOP = 59,
  localparam [5:0] MIN_TOP = 59
) (
  input logic clk,
  input logic reset,
  input logic start_stop,
  output logic [5:0] seconds,
  output logic [5:0] minutes,
  output logic hour
);

  // Divider width: enough bits to count up to CLK_FREQ-1; add +1 in clog2 to
  // ensure at least 1 bit when CLK_FREQ == 1.
  // Typed constants match register widths to avoid lint/widen warnings.
  // Registers with asynchronous active-high reset (wildcard default)
  logic [DIV_W-1:0] div_r;
  logic [5:0] seconds_r;
  logic [5:0] minutes_r;
  logic hour_r;
  // Expose current register values on outputs (combinational view)
  assign seconds = seconds_r;
  assign minutes = minutes_r;
  assign hour = hour_r;
  // Main sequential process: tick on clk rising. The divider only advances when
  // start_stop is high and the stopwatch has not reached one hour. Partial
  // progress in the divider is preserved while paused.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      div_r <= 0;
      hour_r <= 0;
      minutes_r <= 0;
      seconds_r <= 0;
    end else begin
      // If stopwatch is running and hasn't latched hour, advance divider.
      if (start_stop && !hour_r) begin
        // One-second event: divider reached terminal value.
        if (div_r == DIV_TOP_V) begin
          div_r <= 0;
          // Advance time at the one-second boundary.
          if (seconds_r == SEC_TOP) begin
            seconds_r <= 0;
            if (minutes_r == MIN_TOP) begin
              minutes_r <= 0;
              // Reached one hour → set hour flag and hold at 1:00:00 until reset.
              hour_r <= 1'b1;
            end else begin
              minutes_r <= (6 > 1 ? 6 : 1)'(minutes_r + 1);
            end
          end else begin
            seconds_r <= (6 > 1 ? 6 : 1)'(seconds_r + 1);
          end
        end else begin
          // Normal divider increment: preserve lower bits when paused.
          div_r <= (DIV_W > 1 ? DIV_W : 1)'(div_r + 1);
        end
      end
    end
  end

endmodule

