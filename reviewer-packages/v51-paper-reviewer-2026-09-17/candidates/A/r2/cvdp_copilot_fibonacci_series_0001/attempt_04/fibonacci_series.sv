//! ---
//! spec_md: doc/specs/fibonacci_series.md
//! tags: [fibonacci, overflow, sequence]
//! refs:
//!   - "cvdp_copilot_fibonacci_series_0001"
//! ---
//!
//! 32-bit Fibonacci series generator with overflow detection and automatic restart.
/// 32-bit Fibonacci series generator.
///
/// Generates F(0)=0, F(1)=1 and updates every rising clock edge. Detects 33-bit overflow
/// on the next sum; asserts overflow_flag one cycle after detection to expose the last
/// valid 32-bit Fibonacci value on fib_out, then restarts the sequence automatically.
module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  logic [31:0] next_low;
  logic carry;
  //! Design-note: registers follow the spec: RegA = F(n-2) reset 0, RegB = F(n-1) reset 1.
  //! fib_out presents the current Fibonacci value (F(n)) using RegA as the canonical
  //! current output immediately after reset; when an overflow is being reported the
  //! module overrides fib_out to show the last valid value (RegB) while overflow_flag is set.
  // State registers: RegA = F(n-2), RegB = F(n-1)
  logic [31:0] RegA;
  logic [31:0] RegB;
  // Control flags for multi-cycle overflow handling
  logic overflow_detected;
  // set the cycle overflow is seen
  logic overflow_flag_r;
  // driven onto the output; set one cycle after detection
  logic restart_pending;
  // when set, perform restart on next cycle
  // Combinational helpers: compute 32-bit modular sum and carry detection
  assign next_low = 32'(RegA + RegB);
  // modular 32-bit sum for normal update
  assign carry = next_low < RegA;
  // unsigned carry-out detection
  // Output mappings: normally fib_out reflects RegA (F(0) after reset). When overflow flag
  // is asserted, present RegB to expose the last valid Fibonacci number.
  assign fib_out = overflow_flag_r ? RegB : RegA;
  assign overflow_flag = overflow_flag_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      RegA <= 0;
      RegB <= 1;
      overflow_detected <= 1'b0;
      overflow_flag_r <= 1'b0;
      restart_pending <= 1'b0;
    end else begin
      // Restart stage: perform restart now and clear control flags
      if (restart_pending) begin
        RegA <= 0;
        RegB <= 1;
        overflow_detected <= 1'b0;
        overflow_flag_r <= 1'b0;
        restart_pending <= 1'b0;
      end else if (overflow_flag_r) begin
        // The cycle where overflow_flag_r is asserted: keep registers stable to
        // propagate the last valid value on fib_out (we show RegB), then schedule restart next cycle
        RegA <= RegA;
        RegB <= RegB;
        restart_pending <= 1'b1;
      end else if (overflow_detected) begin
        // The cycle after detection: assert overflow_flag_r
        overflow_flag_r <= 1'b1;
        // hold registers steady to propagate final value
        RegA <= RegA;
        RegB <= RegB;
      end else if (carry) begin
        // Detect overflow on next sum and mark for next-cycle flag assertion
        overflow_detected <= 1'b1;
        RegA <= RegA;
        RegB <= RegB;
      end else begin
        // Normal Fibonacci update: shift and write next 32-bit value
        RegA <= RegB;
        RegB <= next_low;
        overflow_detected <= 1'b0;
        overflow_flag_r <= 1'b0;
        restart_pending <= 1'b0;
      end
    end
  end

endmodule

