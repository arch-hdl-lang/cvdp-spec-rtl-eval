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
  // holds current output F(n)
  logic [31:0] regB;
  // holds next value F(n+1) candidate
  // Pending propagation/restart state: 0=normal, 1=propagate overflow, 2=restart
  logic [1:0] phase;
  // Internal flag driven by the state machine (registered)
  logic overflow_flag_reg;
  // Prepare extended-width sum to detect carry beyond 32 bits
  assign a33 = 33'(regA);
  assign b33 = 33'(regB);
  assign next34 = a33 + b33;
  assign overflow_now = next34[32] == 1;
  // Normal operation
  // schedule propagation next cycle
  // advance Fibonacci: regA <- regB, regB <- sum.trunc<32>()
  // Propagate the last valid Fibonacci value and assert the overflow flag
  // keep regA/regB stable so the last value remains visible this cycle
  // schedule restart next cycle
  // phase == 2
  // Restart sequence after propagation cycle
  // Output: normally present current Fibonacci number (regA). During the propagation
  // cycle (phase==1) present regB so the last valid Fibonacci value is visible while
  // overflow_flag is asserted.
  assign fib_out = phase == 1 ? regB : regA;
  assign overflow_flag = overflow_flag_reg;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      overflow_flag_reg <= 1'b0;
      phase <= 0;
      regA <= 0;
      regB <= 1;
    end else begin
      if (phase == 0) begin
        overflow_flag_reg <= 1'b0;
        if (overflow_now) begin
          phase <= 1;
        end else begin
          regA <= regB;
          regB <= 32'(next34);
        end
      end else if (phase == 1) begin
        overflow_flag_reg <= 1'b1;
        phase <= 2;
      end else begin
        overflow_flag_reg <= 1'b0;
        regA <= 0;
        regB <= 1;
        phase <= 0;
      end
    end
  end

endmodule

