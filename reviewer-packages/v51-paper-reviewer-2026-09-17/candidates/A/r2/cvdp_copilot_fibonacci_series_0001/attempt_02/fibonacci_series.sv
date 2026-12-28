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

  logic [32:0] next_ext;
  logic [31:0] next_low;
  //! Design-note: keep outputs as simple wires driven by internal registers; control
  //! uses small 1-bit registers to stage the overflow->flag->restart sequence.
  // State registers: RegA = F(n-2), RegB = F(n-1)
  logic [31:0] RegA;
  logic [31:0] RegB;
  // Control flags for multi-cycle overflow handling
  logic overflow_detected;
  // set the cycle overflow is seen (next_ext[32]==1)
  logic overflow_flag_r;
  // driven onto the output; set one cycle after detection
  logic restart_pending;
  // when set, perform restart on next cycle
  // Combinational helpers
  assign next_ext = RegA + RegB;
  assign next_low = 32'(RegA + RegB);
  // modular 32-bit sum for normal update
  // Output mappings: fib_out reflects the current Fibonacci value stored in RegA
  // (F(n) = RegA). This ensures after reset fib_out == F(0) == 0.
  assign fib_out = RegA;
  assign overflow_flag = overflow_flag_r;
  always_ff @(posedge clk) begin
    // synchronous behavior with active-high reset
    if (rst) begin
      RegA <= 0;
      RegB <= 1;
      overflow_detected <= 1'b0;
      overflow_flag_r <= 1'b0;
      restart_pending <= 1'b0;
    end else if (restart_pending) begin
      // Restart stage: perform restart now and clear control flags
      RegA <= 0;
      RegB <= 1;
      overflow_detected <= 1'b0;
      overflow_flag_r <= 1'b0;
      restart_pending <= 1'b0;
    end else if (overflow_flag_r) begin
      // The cycle where overflow_flag_r is asserted: keep registers stable to
      // propagate the last valid value on fib_out, then schedule restart next cycle
      // preserve RegA/RegB to let fib_out show the final value
      RegA <= RegA;
      RegB <= RegB;
      restart_pending <= 1'b1;
    end else if (overflow_detected) begin
      // The cycle after detection: assert overflow_flag_r
      overflow_flag_r <= 1'b1;
      // hold registers steady to propagate final value
      RegA <= RegA;
      RegB <= RegB;
    end else if (next_ext[32]) begin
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

endmodule

