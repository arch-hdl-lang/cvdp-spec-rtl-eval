module fibonacci_series(
    input  logic clk,
    input  logic rst,
    output logic [31:0] fib_out,
    output logic overflow_flag
);

    // Internal registers holding F(n-2) and F(n-1)
    logic [31:0] RegA, RegB;
    // Detects that next addition would overflow 32 bits
    logic overflow_detected;

    // 33-bit next value to capture carry-out
    wire [32:0] next_fib = {1'b0, RegA} + {1'b0, RegB};

    // Sequential logic: asynchronous reset, synchronous updates on rising edge
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            RegA <= 32'd0;       // F(0)
            RegB <= 32'd1;       // F(1)
            overflow_detected <= 1'b0;
            overflow_flag <= 1'b0;
            fib_out <= 32'd0;
        end else begin
            if (overflow_detected) begin
                // One cycle after overflow was observed: assert overflow_flag,
                // restart sequence and clear the detection flag. Per spec,
                // fib_out resets to 0 during restart and the sequence returns
                // to F(0)=0, F(1)=1.
                RegA <= 32'd0;
                RegB <= 32'd1;
                overflow_flag <= 1'b1;
                overflow_detected <= 1'b0;
                fib_out <= 32'd0;
            end else begin
                // Normal operation: update output with current RegB
                fib_out <= RegB;
                overflow_flag <= 1'b0;

                // Compute next and check for overflow. If next_fib would overflow
                // the 32-bit width, set overflow_detected and do not advance
                // RegA/RegB (so the last valid Fibonacci remains available).
                if (next_fib[32]) begin
                    overflow_detected <= 1'b1;
                    // Keep RegA and RegB unchanged so fib_out shows final value
                end else begin
                    // Advance the Fibonacci sequence
                    RegA <= RegB;
                    RegB <= next_fib[31:0];
                    overflow_detected <= 1'b0;
                end
            end
        end
    end

endmodule
