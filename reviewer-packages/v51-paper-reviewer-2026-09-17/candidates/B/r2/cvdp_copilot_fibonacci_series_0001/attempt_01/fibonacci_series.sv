// fibonacci_series.sv
// 32-bit Fibonacci series generator with overflow detection and automatic restart.
module fibonacci_series (
    input  logic        clk,
    input  logic        rst,
    output logic [31:0] fib_out,
    output logic        overflow_flag
);

// Registers holding F(n-2) and F(n-1)
logic [31:0] reg_a; // F(n-2)
logic [31:0] reg_b; // F(n-1)

// Internal signals
logic [32:0] sum; // 33-bit to detect carry-out
logic        overflow_pending; // one-cycle delayed overflow indicator

assign sum = {1'b0, reg_a} + {1'b0, reg_b};

// Sequential logic with asynchronous active-high reset
always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        reg_a <= 32'd0; // F(0)
        reg_b <= 32'd1; // F(1)
        fib_out <= 32'd0;
        overflow_flag <= 1'b0;
        overflow_pending <= 1'b0;
    end else begin
        // Default: keep overflow_flag low unless we are in the cycle after detection
        if (overflow_pending) begin
            // One cycle after overflow was detected: assert flag and restart sequence
            overflow_flag <= 1'b1;
            reg_a <= 32'd0;
            reg_b <= 32'd1;
            fib_out <= 32'd0;
            overflow_pending <= 1'b0;
        end else if (sum[32]) begin
            // Overflow detected on this cycle: set pending so next cycle reports overflow
            overflow_pending <= 1'b1;
            overflow_flag <= 1'b0;
            // Do not advance the sequence; propagate current reg_b on fib_out
            fib_out <= reg_b;
            // Keep reg_a/reg_b unchanged until restart to preserve last valid value
            reg_a <= reg_a;
            reg_b <= reg_b;
        end else begin
            // Normal operation: advance Fibonacci sequence
            overflow_flag <= 1'b0;
            fib_out <= reg_b;       // output current F(n-1)
            reg_a <= reg_b;         // new F(n-2) <= old F(n-1)
            reg_b <= sum[31:0];     // new F(n-1) <= sum (fits in 32 bits)
            overflow_pending <= 1'b0;
        end
    end
end

endmodule
