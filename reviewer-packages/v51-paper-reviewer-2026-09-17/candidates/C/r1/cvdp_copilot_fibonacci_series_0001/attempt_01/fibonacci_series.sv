// Fibonacci series generator (32-bit) in ARCH HDL
// Generates Fibonacci numbers: F(0)=0, F(1)=1, updates each rising clock.
// Detects 33-bit overflow of next sum; when overflow occurs, sets overflow_flag
// one cycle later, outputs the last valid Fibonacci number, and then restarts.
module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  logic [32:0] a_ext;
  logic [32:0] b_ext;
  logic [32:0] next_ext;
  logic next_overflow;
  // Registered outputs: 1-cycle latency visible at the port
  // Internal state: RegA = F(n-2), RegB = F(n-1)
  logic [31:0] regA;
  logic [31:0] regB;
  logic overflow_pending;
  // widen operands to detect 33rd-bit carry without widening the 32-bit
  // registers; these are combinational wires evaluated from the current regs
  assign a_ext = 33'($unsigned(regA));
  assign b_ext = 33'($unsigned(regB));
  // use wrapping add +% to keep result width 33 (no auto-widen to 34)
  assign next_ext = 33'(a_ext + b_ext);
  assign next_overflow = next_ext[32];
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      fib_out <= 0;
      overflow_flag <= 0;
      overflow_pending <= 0;
      regA <= 0;
      regB <= 1;
    end else begin
      // Overflow-pending state: on the following cycle assert flag and restart
      if (overflow_pending) begin
        regA <= 0;
        regB <= 1;
        overflow_pending <= 1'b0;
        fib_out <= 0;
        // reset output to F(0)
        overflow_flag <= 1'b1;
      end else if (next_overflow) begin
        // one-cycle delayed indicator
        // Detected overflow: propagate last valid value (regB) to output,
        // and arm overflow_pending so next cycle the sequence restarts.
        overflow_pending <= 1'b1;
        fib_out <= regB;
        // current RegB becomes output (last valid)
        overflow_flag <= 1'b0;
      end else begin
        // Normal Fibonacci stepping
        regA <= regB;
        regB <= next_ext[31:0];
        overflow_pending <= 1'b0;
        fib_out <= regB;
        overflow_flag <= 1'b0;
      end
    end
  end

endmodule

