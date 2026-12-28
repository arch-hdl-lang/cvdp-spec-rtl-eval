// cvdp_copilot_perf_counters.sv
// Parameterizable performance counter with software read/clear.
module cvdp_copilot_perf_counters #(
    parameter int CNT_W = 8
) (
    input  wire               clk,
    input  wire               reset,      // active-high asynchronous reset
    input  wire               sw_req_i,   // software request: when high, p_count_o exposes the stored count
    input  wire               cpu_trig_i, // event trigger from CPU pipeline
    output logic [CNT_W-1:0]  p_count_o
);

    // Stored counter register
    logic [CNT_W-1:0] count_q;

    // Combinational output: visible only when sw_req_i is asserted, otherwise zero
    always_comb begin
        if (sw_req_i)
            p_count_o = count_q;
        else
            p_count_o = '0;
    end

    // Sequential logic: positive-edge triggered flip-flops with asynchronous active-high reset
    // Behavior:
    // - On reset: clear count
    // - If sw_req_i is high on the rising edge: the current count is exposed (combinationally) and
    //   then cleared. If cpu_trig_i is also high on that same edge, the counter becomes 1 after the clear.
    // - If sw_req_i is low: normal counting; increment on cpu_trig_i rising-edge sample.
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            count_q <= '0;
        end else begin
            if (sw_req_i) begin
                // software read: clear the stored count, but capture simultaneous trigger as new count = 1
                if (cpu_trig_i)
                    count_q <= {{(CNT_W-1){1'b0}}, 1'b1};
                else
                    count_q <= '0;
            end else begin
                // normal counting window: increment modulo 2**CNT_W when cpu_trig_i is asserted
                if (cpu_trig_i)
                    count_q <= count_q + 1'b1;
                else
                    count_q <= count_q;
            end
        end
    end

endmodule
