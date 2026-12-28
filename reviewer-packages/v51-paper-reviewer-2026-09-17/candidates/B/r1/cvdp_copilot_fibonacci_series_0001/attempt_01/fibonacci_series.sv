// fibonacci_series.sv
// 32-bit Fibonacci series generator with overflow detection and automatic restart
module fibonacci_series (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] fib_out,
    output logic        overflow_flag
);

    // Internal registers: RegA = F(n-2), RegB = F(n-1)
    logic [31:0] regA, regB;
    logic overflow_pending;

    // Next sum (33 bits to detect overflow)
    logic [32:0] next_sum;
    assign next_sum = {1'b0, regA} + {1'b0, regB};

    // Sequential logic: synchronous with asynchronous active-high reset
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            regA <= 32'd0;        // F(0)
            regB <= 32'd1;        // F(1)
            fib_out <= 32'd0;     // output F(0) after reset
            overflow_flag <= 1'b0;
            overflow_pending <= 1'b0;
        end else begin
            if (overflow_pending) begin
                // One-cycle: assert overflow_flag, restart sequence and present F(0)
                regA <= 32'd0;
                regB <= 32'd1;
                fib_out <= 32'd0;
                overflow_flag <= 1'b1;
                overflow_pending <= 1'b0;
            end else if (next_sum[32]) begin
                // Overflow detected: do not accept the overflowing sum,
                // propagate last valid Fibonacci (regB) to output this cycle,
                // and schedule restart on next cycle.
                regA <= regA;
                regB <= regB;
                fib_out <= regB;
                overflow_flag <= 1'b0;
                overflow_pending <= 1'b1;
            end else begin
                // Normal update: shift and accept next sum
                regA <= regB;
                regB <= next_sum[31:0];
                // fib_out shows the current value of regB (previous cycle's F(n-1))
                fib_out <= regB;
                overflow_flag <= 1'b0;
                overflow_pending <= 1'b0;
            end
        end
    end

endmodule
