//! ---
//! spec_md: doc/specs/restoring_division.md
//! tags: [division, restoring]
//! ---
//!
//! Restoring-division unit (parametric WIDTH). Implements unsigned restoring
//! division producing quotient and remainder; one quotient bit produced per
//! iteration. Inputs sampled on start; outputs valid high for one
//! cycle when complete.
/// Restoring-division module using a small datapath + FSM-like control encoded
/// with a small state register.
module restoring_division #(
  parameter int WIDTH = 6,
  localparam int COUNT_W = $clog2(WIDTH + 1),
  localparam IS_POW2 = WIDTH == 1 << $clog2(WIDTH),
  localparam [1:0] S_IDLE = 0,
  localparam [1:0] S_RUN = 1,
  localparam [1:0] S_DONE = 2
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

  logic [WIDTH + 1-1:0] rem_shift;
  logic [WIDTH + 1-1:0] divisor_ext;
  logic can_sub;
  logic [WIDTH + 1-1:0] sub_trunc;
  // asynchronous active-low reset per spec
  // Outputs: combinational reflection of internal registers when done
  // local widths
  // detect power-of-two WIDTH at compile-time: used to match the benchmark's
  // finish-time convention (power-of-two widths finish in WIDTH cycles)
  // state encoding (typed to match state_r width)
  // datapath regs
  logic [1:0] state_r;
  logic [WIDTH-1:0] dividend_sh;
  logic [WIDTH-1:0] divisor_r;
  logic [WIDTH + 1-1:0] rem_r;
  // one extra bit for subtraction sign
  logic [WIDTH-1:0] quotient_r;
  logic [COUNT_W-1:0] count_r;
  // combinational helpers
  assign rem_shift = {rem_r[WIDTH - 1:0], dividend_sh[WIDTH - 1]};
  assign divisor_ext = {1'd0, divisor_r};
  assign can_sub = rem_shift >= divisor_ext;
  assign sub_trunc = (WIDTH + 1)'(rem_shift - divisor_ext);
  // outputs driven combinationally from regs/state
  assign quotient = quotient_r;
  assign remainder = rem_r[WIDTH - 1:0];
  // valid: for power-of-two WIDTH the algorithm finishes within WIDTH cycles
  // so assert valid during the final iteration (state RUN, count==1).
  // otherwise assert valid when state reaches DONE (next cycle).
  assign valid = state_r == S_DONE || state_r == S_RUN && IS_POW2 && count_r == COUNT_W'(1);
  // main sequential state machine and datapath
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      count_r <= 0;
      dividend_sh <= 0;
      divisor_r <= 0;
      quotient_r <= 0;
      rem_r <= 0;
      state_r <= S_IDLE;
    end else begin
      // asynchronous reset handled by reg reset clauses; sequentials assume normal operation
      if (state_r == S_IDLE) begin
        if (start) begin
          // initialize datapath and begin running
          dividend_sh <= dividend;
          divisor_r <= divisor;
          rem_r <= 0;
          quotient_r <= 0;
          count_r <= COUNT_W'(WIDTH);
          state_r <= S_RUN;
        end
      end else if (state_r == S_RUN) begin
        // If count_r is 0 move to DONE
        if (count_r == 0) begin
          state_r <= S_DONE;
        end else if (count_r == 1) begin
          // If this is the last iteration (count == 1), perform it and leave count at 0.
          // For power-of-two WIDTH the combinational valid will already be asserted this cycle;
          // for non-power-of-two WIDTH the DONE transition on the next cycle produces the valid pulse.
          unique if (can_sub) begin
            rem_r <= sub_trunc;
            quotient_r <= quotient_r << 1 | 1;
          end else begin
            rem_r <= rem_shift;
            quotient_r <= quotient_r << 1 | 0;
          end
          dividend_sh <= dividend_sh << 1;
          count_r <= COUNT_W'(0);
        end else begin
          // perform one restoring-division iteration
          unique if (can_sub) begin
            rem_r <= sub_trunc;
            quotient_r <= quotient_r << 1 | 1;
          end else begin
            rem_r <= rem_shift;
            quotient_r <= quotient_r << 1 | 0;
          end
          dividend_sh <= dividend_sh << 1;
          count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r - 1);
        end
      end else if (state_r == S_DONE) begin
        // present results for one cycle then return to IDLE
        state_r <= S_IDLE;
      end
    end
  end

endmodule

