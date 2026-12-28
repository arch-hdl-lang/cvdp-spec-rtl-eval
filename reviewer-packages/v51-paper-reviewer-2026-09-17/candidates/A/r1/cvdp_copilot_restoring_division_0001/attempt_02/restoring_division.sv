//! ---
//! spec_md: doc/specs/restoring_division.md
//! tags: [division, restoring]
//! ---
//!
//! Restoring-division unit (parametric WIDTH).  Implements unsigned division
//! using the classic restoring division algorithm.  Inputs are sampled on
//! start; outputs (quotient, remainder) become valid for one cycle when done.
/// Restoring division module using a small datapath + control state machine.
module restoring_division #(
  parameter int WIDTH = 6,
  localparam int EXT = WIDTH + 1,
  localparam int IDX_W = $clog2(WIDTH),
  localparam int S_IDLE = 0,
  localparam int S_DIV = 1,
  localparam int S_DONE = 2,
  localparam int S_WAIT = 3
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

  logic [EXT-1:0] rem_shift;
  logic [EXT-1:0] divisor_ext;
  logic [EXT-1:0] trial;
  logic [WIDTH-1:0] mask;
  // Ports
  // Local sizes
  // remainder width during trial
  // index width: enough to index WIDTH bits
  // State encoding
  // extra idle cycle when WIDTH not power-of-two
  // Registers (all reset by active-low async rst -> 0)
  logic [WIDTH-1:0] dividend_r;
  logic [WIDTH-1:0] divisor_r;
  logic [WIDTH-1:0] quot_r;
  logic [EXT-1:0] rem_r;
  logic [IDX_W-1:0] bit_idx;
  logic [31:0] state_r;
  // Combinational helpers (scope-level lets)
  assign rem_shift = {rem_r[WIDTH - 1:0], dividend_r[bit_idx]};
  assign divisor_ext = EXT'($unsigned(divisor_r));
  assign trial = EXT'(rem_shift - divisor_ext);
  assign mask = WIDTH'(1) << bit_idx;
  // Combinational outputs
  assign quotient = quot_r;
  assign remainder = rem_r[WIDTH - 1:0];
  assign valid = state_r == S_DONE;
  // Sequential control and datapath
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      bit_idx <= 0;
      dividend_r <= 0;
      divisor_r <= 0;
      quot_r <= 0;
      rem_r <= 0;
      state_r <= 0;
    end else begin
      // Default: hold values (regs already default-reset to 0)
      if (state_r == S_IDLE) begin
        // Start sampling inputs on the cycle start==1 while in IDLE.
        if (start) begin
          dividend_r <= dividend;
          divisor_r <= divisor;
          rem_r <= 0;
          quot_r <= 0;
          // initial bit index = WIDTH-1
          bit_idx <= IDX_W'(WIDTH - 1);
          state_r <= S_DIV;
        end
      end else if (state_r == S_DIV) begin
        // If trial MSB is 0 then subtraction was non-negative: accept and set
        // quotient bit; otherwise restore (keep rem_shift) and leave quotient bit 0.
        if (trial[EXT - 1] == 0) begin
          rem_r <= trial;
          quot_r <= quot_r | mask;
        end else begin
          rem_r <= rem_shift;
        end
        // Decrement index; if this iteration processed bit 0, move to either
        // DONE (if WIDTH is a power-of-two) or a WAIT cycle then DONE.
        if (bit_idx == 0) begin
          if (1 << IDX_W != WIDTH) begin
            state_r <= S_WAIT;
          end else begin
            state_r <= S_DONE;
          end
        end else begin
          bit_idx <= (IDX_W > 1 ? IDX_W : 1)'(bit_idx - 1);
        end
      end else if (state_r == S_WAIT) begin
        // Extra cycle requested by the spec for non-power-of-two WIDTHs; hold
        // outputs steady and move to DONE next cycle.
        state_r <= S_DONE;
      end else if (state_r == S_DONE) begin
        // Present outputs for one cycle, then return to IDLE
        state_r <= S_IDLE;
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_bitsel_0: assert property (@(posedge clk) disable iff (!rst) (((!(state_r == S_IDLE)) && (state_r == S_DIV)) |-> (int'(EXT - 1) < (EXT))))
    else $fatal(1, "BOUNDS VIOLATION: restoring_division._auto_bound_bitsel_0");
  // synopsys translate_on

endmodule

