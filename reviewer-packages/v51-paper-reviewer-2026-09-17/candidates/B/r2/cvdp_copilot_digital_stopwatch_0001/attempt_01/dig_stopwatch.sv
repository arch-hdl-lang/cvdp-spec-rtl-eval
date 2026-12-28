// Digital Stopwatch - dig_stopwatch.sv
// Counts seconds, minutes, and signals when one hour reached.
module dig_stopwatch #(
    parameter int CLK_FREQ = 50_000_000
) (
    input  logic clk,
    input  logic reset,       // asynchronous active-high
    input  logic start_stop,  // high = run, low = pause
    output logic [5:0] seconds,
    output logic [5:0] minutes,
    output logic       hour
);

    // width to hold values up to CLK_FREQ-1; ensure at least 32 bits to avoid width warnings
    localparam int COUNT_WIDTH = (CLK_FREQ > 1) ? $clog2(CLK_FREQ) : 1;
    localparam int CNTW = (COUNT_WIDTH > 32) ? COUNT_WIDTH : 32;
    localparam logic [CNTW-1:0] MAX_COUNT = CLK_FREQ - 1;

    // clock divider counter
    logic [CNTW-1:0] clk_cnt;

    // combinational detect of one-second event based on current counter value
    wire second_pulse = (clk_cnt == MAX_COUNT) && start_stop && !hour;

    // Divider: counts only when running and hour not reached. Holds on pause.
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            clk_cnt <= '0;
        end else if (hour) begin
            // Stop advancing when hour reached; retain current cnt value (spec: hold progress)
            clk_cnt <= clk_cnt;
        end else if (start_stop) begin
            if (clk_cnt == MAX_COUNT)
                clk_cnt <= '0;
            else
                clk_cnt <= clk_cnt + 1'b1;
        end else begin
            // paused: retain divider state
            clk_cnt <= clk_cnt;
        end
    end

    // Time counters: update on the rising-edge-aligned one-second pulse
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            seconds <= 6'd0;
            minutes <= 6'd0;
            hour    <= 1'b0;
        end else if (hour) begin
            // Hold at 1 hour, 0 minutes, 0 seconds until reset
            seconds <= 6'd0;
            minutes <= 6'd0;
            hour    <= 1'b1;
        end else if (second_pulse) begin
            if (seconds == 6'd59) begin
                seconds <= 6'd0;
                if (minutes == 6'd59) begin
                    minutes <= 6'd0;
                    hour    <= 1'b1; // reached one hour
                end else begin
                    minutes <= minutes + 1'b1;
                end
            end else begin
                seconds <= seconds + 1'b1;
            end
        end
    end

endmodule
