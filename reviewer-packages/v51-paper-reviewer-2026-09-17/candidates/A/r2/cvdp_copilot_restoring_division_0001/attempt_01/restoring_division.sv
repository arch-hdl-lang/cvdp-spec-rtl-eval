//! ---
//! spec_md: doc/specs/restoring_division.md
//! tags: [arithmetic, division, restoring]
//! ---
//!
//! Restoring-division implementation in ARCH HDL. Multi-cycle, radix-2
//! restoring algorithm producing quotient and remainder for unsigned operands.
/// Restoring-division top-level module.
///
/// Implements the classical shift-subtract-restore algorithm over WIDTH
/// cycles (one quotient bit produced per cycle). Inputs are sampled on
/// start; outputs are presented with valid asserted for one cycle.
module restoring_division #(
  parameter int WIDTH = 6,
  localparam int W = WIDTH,
  localparam int COUNT_W = $clog2(W)
) (
  input logic clk,
  input logic rst,
  input logic start,
  input logic [WIDTH-1:0] dividend,
  input logic [WIDTH-1:0] divisor,
  output logic [WIDTH-1:0] quotient,
  output logic [WIDTH-1:0] remainder,
  output logic valid
);

  logic [0:0] next_bit;
  logic [W + 1-1:0] rem_shift;
  logic [W + 1-1:0] div_ext;
  logic [W + 2-1:0] diff;
  // Ports
  // active-low asynchronous reset
  // Registered outputs (1-cycle visible latency)
  //! Internal parameters and state
  /// Shift-register holding the remaining dividend bits (MSB available at [W-1]).
  logic [W-1:0] dividend_shift;
  /// Stored divisor (W bits)
  logic [W-1:0] divisor_reg;
  /// Running remainder (W bits)
  logic [W-1:0] rem_r;
  /// Accumulating quotient (W bits)
  logic [W-1:0] q_r;
  /// Iteration counter (counts down from W-1 to 0)
  logic [COUNT_W-1:0] count_r;
  /// Running flag
  logic running;
  // Combinational helpers sampled from the current registers (pre-update).
  assign next_bit = dividend_shift[W - 1];
  assign rem_shift = {rem_r, next_bit};
  assign div_ext = (W + 1)'($unsigned(divisor_reg));
  // subtraction of two (W+1)-bit numbers yields (W+2)-bit result
  assign diff = rem_shift - div_ext;
  // Default clock for sequential logic in this module
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      count_r <= 0;
      dividend_shift <= 0;
      divisor_reg <= 0;
      q_r <= 0;
      rem_r <= 0;
      running <= 1'b0;
    end else begin
      // Asynchronous active-low reset is declared on regs; the seq reset
      // guard below mirrors the intended behaviour for other ports/outputs.
      if (!rst) begin
        dividend_shift <= 0;
        divisor_reg <= 0;
        rem_r <= 0;
        q_r <= 0;
        count_r <= 0;
        running <= 1'b0;
      end
      // Normal operation
      if (rst) begin
        if (!running) begin
          // Idle: accept a new division when start asserted and previous
          // result has been observed (the harness ensures start timing).
          if (start) begin
            dividend_shift <= dividend;
            divisor_reg <= divisor;
            rem_r <= 0;
            q_r <= 0;
            // load iteration count: W-1
            count_r <= COUNT_W'(W - 1);
            running <= 1'b1;
          end
        end else begin
          // One iteration of restoring division per clock
          if (diff[W + 1] == 0) begin
            // subtraction non-negative: quotient bit = 1; keep diff as new remainder
            q_r <= q_r << 1 | 1;
            rem_r <= diff[W - 1:0];
          end else begin
            // subtraction negative: quotient bit = 0; restore previous remainder
            q_r <= q_r << 1 | 0;
            rem_r <= rem_shift[W - 1:0];
          end
          // shift dividend window
          dividend_shift <= dividend_shift << 1;
          // finish condition: last iteration when count_r == 0
          if (count_r == 0) begin
            running <= 1'b0;
          end else begin
            count_r <= COUNT_W'(count_r - 1);
          end
        end
      end
    end
  end
  always_ff @(posedge clk) begin
    if (!rst) begin
      quotient <= 0;
      remainder <= 0;
      valid <= 1'b0;
    end
    if (rst) begin
      if (!running) begin
        valid <= 1'b0;
      end else if (count_r == 0) begin
        quotient <= q_r;
        remainder <= rem_r;
        valid <= 1'b1;
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_bitsel_0: assert property (@(posedge clk) disable iff (!rst) (((rst) && (!(!running))) |-> (int'(W + 1) < (0))))
    else $fatal(1, "BOUNDS VIOLATION: restoring_division._auto_bound_bitsel_0");
  // synopsys translate_on

endmodule

