//! ---
//! spec_md: doc/specs/fibonacci_series.md
//! tags: [fibonacci, sequence, overflow]
//! ---
//!
//! 32-bit Fibonacci series generator with overflow detection and automatic restart.
///
/// Generates a 32-bit Fibonacci sequence (F(0)=0, F(1)=1). Detects 33-bit overflow
/// of the sum; when overflow is detected the design raises an overflow flag one
/// cycle later to propagate the final Fibonacci value, then restarts the series.
module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  logic [32:0] next_sum;
  //! Produces the canonical Fibonacci stream. Chosen as a simple sequential
  //! generator with explicit overflow handling and asynchronous active-high reset.
  // active-high asynchronous reset
  // registered output, 1-cycle latency
  // asserted one cycle after overflow detection
  // State registers (asynchronous active-high reset values)
  logic [31:0] regA;
  // holds F(n-2)
  logic [31:0] regB;
  // holds F(n-1)
  // Control flags
  logic overflow_pending;
  // set when overflow detected (one-cycle delay)
  logic restart_pending;
  // after overflow flag asserted, restart on next cycle
  logic overflow_flag_r;
  // registered view of overflow_flag
  // combinational helper: 33-bit sum to detect overflow (bit 32 = carry-out)
  assign next_sum = 33'(33'(regA) + 33'(regB));
  // Expose overflow_flag as the registered view
  assign overflow_flag = overflow_flag_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      fib_out <= 0;
      overflow_flag_r <= 0;
      overflow_pending <= 0;
      regA <= 0;
      regB <= 1;
      restart_pending <= 0;
    end else begin
      // restart_pending has highest priority: perform the automatic restart
      if (restart_pending) begin
        regA <= 0;
        regB <= 1;
        overflow_flag_r <= 0;
        restart_pending <= 0;
        overflow_pending <= 0;
        // after restart request, present F(0) on the output (0)
        fib_out <= 0;
      end else if (overflow_pending) begin
        // if an overflow was detected on the previous cycle, assert the reported flag
        // propagate the final Fibonacci value on the output by scheduling the
        // current regB to appear on fib_out (it becomes visible this cycle),
        // assert the overflow flag, and request a restart on the following cycle.
        overflow_flag_r <= 1;
        restart_pending <= 1;
        overflow_pending <= 0;
        fib_out <= regB;
      end else if (next_sum[32]) begin
        // Normal generation path
        // overflow detected: arrange to assert overflow_flag next cycle while
        // preserving regA/regB so the final value (regB) remains observable.
        overflow_pending <= 1;
        // ensure the output will present the final Fibonacci value on the next cycle
        fib_out <= regB;
      end else begin
        // shift and store next Fibonacci value (modular 32-bit arithmetic)
        regA <= regB;
        regB <= next_sum[31:0];
        // schedule output to follow the new regB value on the following cycle
        fib_out <= regB;
      end
    end
  end

endmodule

