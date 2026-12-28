// Digital Stopwatch - dig_stopwatch.sv
module dig_stopwatch #(
    parameter int CLK_FREQ = 50_000_000
) (
    input  logic clk,
    input  logic reset,       // asynchronous active-high reset
    input  logic start_stop,  // high = running, low = paused
    output logic [5:0] seconds,
    output logic [5:0] minutes,
    output logic       hour
);

// compute required width for tick counter
localparam int TICKS_WIDTH = (CLK_FREQ > 1) ? $clog2(CLK_FREQ) : 1;

// max tick value of width TICKS_WIDTH to avoid width-expansion warnings
// tick counter counts clock cycles up to CLK_FREQ-1 when running
logic [TICKS_WIDTH-1:0] tick_cnt;

// one-second pulse: true when tick_cnt equals CLK_FREQ-1 and running
// use an explicit cast to the tick_cnt width to avoid width-expansion warnings
wire sec_pulse = (tick_cnt == TICKS_WIDTH'(CLK_FREQ - 1)) && start_stop && !hour;

// tick counter: increments only when running and hour not reached
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        tick_cnt <= '0;
    end else begin
        if (start_stop && !hour) begin
            if (tick_cnt == TICKS_WIDTH'(CLK_FREQ - 1))
                tick_cnt <= '0;
            else
                tick_cnt <= tick_cnt + 1;
        end else begin
            // paused or hour reached: hold current tick count
            tick_cnt <= tick_cnt;
        end
    end
end

// time counters update on sec_pulse rising (sampled on clk)
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        seconds <= 6'd0;
        minutes <= 6'd0;
        hour    <= 1'b0;
    end else begin
        if (sec_pulse && !hour) begin
            if (seconds == 6'd59) begin
                seconds <= 6'd0;
                if (minutes == 6'd59) begin
                    minutes <= 6'd0;
                    // reached 1 hour: set hour flag and hold at 1:00:00
                    hour <= 1'b1;
                end else begin
                    minutes <= minutes + 6'd1;
                end
            end else begin
                seconds <= seconds + 6'd1;
            end
        end
        // else hold current values (including when hour==1)
    end
end

endmodule
