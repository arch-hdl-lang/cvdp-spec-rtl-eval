// Digital stopwatch: counts seconds, minutes, and a single hour flag.
module dig_stopwatch
  #(parameter integer CLK_FREQ = 50000000)
  (
   input  wire clk,
   input  wire reset,        // asynchronous active-high
   input  wire start_stop,   // 1 = running, 0 = paused
   output reg  [5:0] seconds,
   output reg  [5:0] minutes,
   output reg        hour
  );

  // counter width for clock divider
  localparam integer CNT_WIDTH = (CLK_FREQ <= 1) ? 1 : $clog2(CLK_FREQ);
  // suppress width-truncation lint for parameter-derived constant
  // verilator lint_off WIDTHTRUNC
  localparam [CNT_WIDTH-1:0] LIMIT = CLK_FREQ - 1;
  // verilator lint_on WIDTHTRUNC

  reg [CNT_WIDTH-1:0] cycle_cnt;
  reg sec_pulse;

  // Asynchronous reset, clocked logic
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      cycle_cnt <= '0;
      sec_pulse <= 1'b0;
      seconds   <= 6'd0;
      minutes   <= 6'd0;
      hour      <= 1'b0;
    end else begin
      // default: no pulse
      sec_pulse <= 1'b0;

      // If hour reached, hold at 1:00:00 until reset
      if (hour) begin
        // freeze cycle counter and outputs
        cycle_cnt <= cycle_cnt;
        seconds <= 6'd0;
        minutes <= 6'd0;
        hour <= 1'b1;
      end else begin
        // Only advance divider while running (start_stop==1)
        if (start_stop) begin
          if (cycle_cnt == LIMIT) begin
            cycle_cnt <= '0;
            sec_pulse <= 1'b1; // one-clock pulse
          end else begin
            cycle_cnt <= cycle_cnt + 1'b1;
          end
        end else begin
          // paused: hold cycle counter and no pulse
          cycle_cnt <= cycle_cnt;
        end

        // Update time counters on the one-second pulse
        if (sec_pulse) begin
          if (seconds == 6'd59) begin
            seconds <= 6'd0;
            if (minutes == 6'd59) begin
              minutes <= 6'd0;
              hour <= 1'b1; // reached one hour, latch hour and hold at 1:00:00
              seconds <= 6'd0;
              minutes <= 6'd0;
            end else begin
              minutes <= minutes + 1'b1;
            end
          end else begin
            seconds <= seconds + 1'b1;
          end
        end
      end
    end
  end

endmodule
