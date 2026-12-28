// cvdp_copilot_perf_counters.sv
// Parameterizable performance counter with software-read/reset behavior

module cvdp_copilot_perf_counters #(
    parameter int CNT_W = 8
)(
    input  logic                 clk,
    input  logic                 reset,      // active-high asynchronous reset
    input  logic                 sw_req_i,   // software request (read)
    input  logic                 cpu_trig_i, // CPU trigger event
    output logic [CNT_W-1:0]     p_count_o
);

    // Stored counter register
    logic [CNT_W-1:0] count_q;

    // Combinational output: expose stored count only while sw_req_i is asserted
    assign p_count_o = sw_req_i ? count_q : {CNT_W{1'b0}};

    // Sequential logic: posedge clock, asynchronous active-high reset
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            count_q <= {CNT_W{1'b0}};
        end else begin
            if (sw_req_i) begin
                // On a software read (on the rising edge), clear the old count.
                // If a CPU trigger is present simultaneously, start the new window with count = 1.
                if (cpu_trig_i) begin
                    count_q <= {{(CNT_W-1){1'b0}}, 1'b1};
                end else begin
                    count_q <= {CNT_W{1'b0}};
                end
            end else begin
                // Normal counting window: increment on cpu_trig_i (modular arithmetic)
                if (cpu_trig_i) begin
                    count_q <= count_q + 1'b1;
                end else begin
                    count_q <= count_q;
                end
            end
        end
    end

endmodule
