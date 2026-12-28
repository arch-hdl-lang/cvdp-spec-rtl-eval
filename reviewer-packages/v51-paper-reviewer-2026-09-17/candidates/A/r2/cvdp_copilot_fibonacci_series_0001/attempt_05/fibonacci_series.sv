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
  //! Design-note: registers follow the spec: RegA holds the current Fibonacci value
  //! visible on fib_out; RegB holds the next Fibonacci value candidate.
  logic [31:0] RegA;
  logic [31:0] RegB;
  // Control flags for multi-cycle overflow handling
  logic overflow_detected;
  // set in the cycle where next sum will overflow
  logic overflow_flag_r;
  // asserted one cycle after detection
  logic restart_pending;
  // when set, perform restart on next cycle
  // Compute modular 32-bit sum and unsigned carry detection
  assign next_low = 32'(RegA + RegB);
  assign carry = next_low < RegA || next_low < RegB;
  // Output: fib_out presents the current Fibonacci number (RegA)
  assign fib_out = RegA;
  assign overflow_flag = overflow_flag_r;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      RegA <= 0;
      RegB <= 1;
      overflow_detected <= 1'b0;
      overflow_flag_r <= 1'b0;
      restart_pending <= 1'b0;
    end else begin
      // Apply restart when pending: reset sequence to F0/F1 and clear flags
      if (restart_pending) begin
        RegA <= 0;
        RegB <= 1;
        overflow_detected <= 1'b0;
        overflow_flag_r <= 1'b0;
        restart_pending <= 1'b0;
      end else if (overflow_detected) begin
        // This cycle: assert overflow_flag and schedule restart next cycle.
        overflow_flag_r <= 1'b1;
        // hold the last valid Fibonacci number in RegA; schedule restart next cycle
        restart_pending <= 1'b1;
      end else begin
        // Normal update path: compute next Fibonacci and, if carry (overflow will occur
        // for the following next), mark overflow_detected but still perform the update so
        // the last valid 32-bit Fibonacci value appears on fib_out.
        RegA <= RegB;
        RegB <= next_low;
        overflow_detected <= carry;
      end
    end
  end

endmodule

