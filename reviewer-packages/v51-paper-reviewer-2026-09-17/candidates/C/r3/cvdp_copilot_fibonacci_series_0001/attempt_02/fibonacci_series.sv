/// Fibonacci series generator (32-bit) in ARCH HDL
module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  logic [32:0] next_fib;
  // Internal registers: RegA = F(n-2), RegB = F(n-1)
  logic [31:0] reg_a;
  logic [31:0] reg_b;
  // Registered output holding the visible fibonacci value (see spec)
  logic [31:0] fib_out_r;
  // Overflow staging: detection sets pending; the next cycle asserts overflow_flag
  logic overflow_pending;
  logic overflow_flag_r;
  // Compute next Fibonacci with one extra bit to detect 33-bit overflow
  assign next_fib = reg_a + reg_b;
  // Combinational output binds
  assign fib_out = fib_out_r;
  assign overflow_flag = overflow_flag_r;
  // Sequential behavior on rising clock
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      fib_out_r <= 0;
      overflow_flag_r <= 0;
      overflow_pending <= 0;
      reg_a <= 0;
      reg_b <= 1;
    end else begin
      // Default: clear pending/flag on reset is handled by reg reset declarations
      if (overflow_pending) begin
        // One cycle after detection: assert overflow flag and restart sequence
        overflow_flag_r <= 1'b1;
        overflow_pending <= 1'b0;
        reg_a <= 0;
        reg_b <= 1;
        fib_out_r <= 0;
      end else if (next_fib[32]) begin
        // output F(0) after restart
        // Overflow detected: hold state, present final value (RegB) on output
        overflow_pending <= 1'b1;
        // preserve reg_a, reg_b (no update)
        fib_out_r <= reg_b;
      end else begin
        // Normal update: advance the Fibonacci sequence
        // Per spec, fib_out should present the current RegB (F(n-1)).
        // Update registers: RegA becomes old RegB, RegB becomes next_fib.
        reg_a <= reg_b;
        reg_b <= 32'(next_fib);
        // Present the current RegB (old value) on the visible output
        fib_out_r <= reg_b;
      end
    end
  end

endmodule

