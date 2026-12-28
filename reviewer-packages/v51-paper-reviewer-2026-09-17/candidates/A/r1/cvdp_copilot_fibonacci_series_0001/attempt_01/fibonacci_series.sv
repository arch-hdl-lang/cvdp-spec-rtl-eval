//! ---
//! spec_md: doc/specs/fibonacci_series.md
//! tags: [fibonacci, sequence, overflow]
//! ---
//!
//! 32-bit Fibonacci series generator with overflow detection and automatic restart.
//!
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
  // current Fibonacci output (F(n))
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
  // Output semantics: expose the current Fibonacci value F(n).
  // We choose to present F(n) as the value in regA (F(n-2)) sampled as the
  // canonical stream starting 0,1,1,2,... with initial fib_out = 0 after reset.
  assign fib_out = regA;
  assign overflow_flag = overflow_flag_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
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
      end else if (overflow_pending) begin
        // if an overflow was detected on the previous cycle, assert the reported flag
        // propagate the final Fibonacci value on the output by NOT updating the
        // regA/regB pair this cycle; instead assert the overflow flag and request
        // a restart on the following cycle.
        overflow_flag_r <= 1;
        restart_pending <= 1;
        overflow_pending <= 0;
      end else if (next_sum[32]) begin
        // Normal generation path
        // overflow detected: arrange to assert overflow_flag next cycle while
        // preserving regA/regB so the final value remains observable.
        overflow_pending <= 1;
      end else begin
        // shift and store next Fibonacci value (modular 32-bit arithmetic)
        regA <= regB;
        regB <= next_sum[31:0];
      end
    end
  end

endmodule

