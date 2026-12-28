// cvdp_copilot_perf_counters.sv
// Parameterizable performance counter with software-controlled read/clear.
// - Asynchronous active-high reset
// - Increment on posedge clk when cpu_trig_i is high
// - While sw_req_i is high, p_count_o exposes the current stored count
// - On any rising clock with sw_req_i high the stored count is cleared;
//   if cpu_trig_i is also high on that same edge the new stored value becomes 1
// - Counter wraps modulo 2**CNT_W
module cvdp_copilot_perf_counters #(
    parameter int CNT_W = 8
) (
    input  logic                 clk,
    input  logic                 reset,      // active-high asynchronous reset
    input  logic                 sw_req_i,   // software request (read)
    input  logic                 cpu_trig_i, // CPU trigger event
    output logic [CNT_W-1:0]     p_count_o
);

    // Stored counter
    logic [CNT_W-1:0] count_q;

    // Combinational output: present count only while sw_req_i is asserted,
    // otherwise zero as required.
    assign p_count_o = sw_req_i ? count_q : {CNT_W{1'b0}};

    // Sequential logic: posedge clock, async reset.
    // Behavior:
    //  - reset -> 0
    //  - if sw_req_i on rising edge: clear stored count to 0, but if cpu_trig_i also
    //    high on that same edge start new window with count = 1
    //  - else if cpu_trig_i on rising edge: increment stored count (wrap naturally)
    //  - otherwise hold
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            count_q <= '0;
        end else begin
            if (sw_req_i) begin
                // Clear/read behavior: old count is visible combinationally while sw_req_i is high.
                // On the clock edge we reset the stored count; if cpu_trig_i is high on this same
                // edge, record that event as the first count in the new window.
                if (cpu_trig_i) begin
                    // set to 1 (lower bits zero)
                    count_q <= {{(CNT_W-1){1'b0}}, 1'b1};
                end else begin
                    count_q <= '0;
                end
            end else begin
                // Normal counting when not being read
                if (cpu_trig_i) begin
                    count_q <= count_q + {{(CNT_W-1){1'b0}}, 1'b1};
                end else begin
                    count_q <= count_q;
                end
            end
        end
    end

endmodule
