//! ---
//! spec_md: doc/specs/fibonacci_series.md
//! tags: [fibonacci, sequence, overflow]
//! refs:
//!   - "cvdp-copilot-fibonacci-series-0001"
//! ---
//!
//! 32-bit Fibonacci series generator with one-cycle-delayed overflow flag.
/// Generates a 32-bit Fibonacci sequence (F(0)=0, F(1)=1). Detects 33-bit overflow
/// on the next sum; when overflow is detected the design asserts an overflow flag
/// one cycle later to expose the last valid 32-bit Fibonacci value, then restarts
/// the sequence automatically.
module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  logic [32:0] a33;
  logic [32:0] b33;
  logic [33:0] next34;
  logic overflow_now;
  //! Produces the Fibonacci numbers on fib_out and raises overflow_flag for one cycle
  //! after a detected 33-bit carry; uses asynchronous active-high reset.
  // Registers holding F(n-2) and F(n-1)
  logic [31:0] regA;
  logic [31:0] regB;
  // Pending overflow marker: when set, next cycle asserts overflow_flag and resets sequence
  logic pending_overflow;
  logic overflow_flag_reg;
  // Compute 34-bit sum to detect carry beyond 32 bits
  assign a33 = 33'(regA);
  assign b33 = 33'(regB);
  assign next34 = a33 + b33;
  assign overflow_now = next34[32] == 1;
  // Default clocking
  // If a pending overflow was scheduled last cycle, assert the flag this cycle
  // and restart the sequence (RegA=0, RegB=1). Keep pending cleared.
  // Normal operation: check for overflow on the computed sum
  // Schedule overflow for next cycle; hold registers so the final fibonacci value
  // remains observable on fib_out while overflow_flag is asserted next cycle.
  // No overflow: advance the Fibonacci sequence
  // Outputs: combinational view of current register values / flag
  assign fib_out = regB;
  assign overflow_flag = overflow_flag_reg;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      overflow_flag_reg <= 1'b0;
      pending_overflow <= 1'b0;
      regA <= 0;
      regB <= 1;
    end else begin
      if (pending_overflow) begin
        overflow_flag_reg <= 1'b1;
        regA <= 0;
        regB <= 1;
        pending_overflow <= 1'b0;
      end else if (overflow_now) begin
        pending_overflow <= 1'b1;
        overflow_flag_reg <= 1'b0;
      end else begin
        regA <= regB;
        regB <= 32'(next34);
        overflow_flag_reg <= 1'b0;
      end
    end
  end

endmodule

