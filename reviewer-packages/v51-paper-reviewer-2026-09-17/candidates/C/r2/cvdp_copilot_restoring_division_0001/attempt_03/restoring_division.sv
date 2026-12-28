/* verilator lint_off SYNCASYNCNET */
/// Restoring-division unit implementing unsigned restoring division.
/// Parameterized by WIDTH; performs iterative restoring division over WIDTH iterations.
module restoring_division #(
  parameter int WIDTH = 6,
  localparam int REM_W = WIDTH + 1,
  localparam int COUNT_W = $clog2(WIDTH + 1)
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

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    RUN = 2'd1,
    DONE = 2'd2
  } restoring_division_state_t;
  
  restoring_division_state_t state_r, state_next;
  
  logic [WIDTH-1:0] dividend_sh;
  logic [WIDTH-1:0] divisor_r;
  logic [REM_W-1:0] rem_sh;
  logic [WIDTH-1:0] quotient_sh;
  logic [COUNT_W-1:0] cnt;
  
  logic [REM_W-1:0] next_rem;
  assign next_rem = rem_sh << 1 | REM_W'($unsigned(dividend_sh[WIDTH - 1]));
  logic [REM_W-1:0] divisor_ext;
  assign divisor_ext = REM_W'($unsigned(divisor_r));
  
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      state_r <= IDLE;
      dividend_sh <= 0;
      divisor_r <= 0;
      rem_sh <= 0;
      quotient_sh <= 0;
      cnt <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Clock and active-low asynchronous reset
          // Local widths and counters
          // Datapath registers (reset to zero)
          // Combinational helpers (visible to seq blocks): shifted remainder candidate and
          // zero-extended divisor for the comparison/subtract step.
          // Outputs are driven by the FSM's default comb (below).  See fsm default block.
          // FSM controlling the iterative restoring division
          // Default combinational outputs applied in every state unless overridden.
          // Capture inputs on the cycle start is asserted and move to RUN
          if (start) begin
            dividend_sh <= dividend;
            divisor_r <= divisor;
            rem_sh <= 0;
            quotient_sh <= 0;
            cnt <= COUNT_W'(WIDTH);
          end
        end
        RUN: begin
          // Iterative step: shift-in next dividend bit, attempt subtract, set quotient bit
          if (cnt != 0) begin
            // shift dividend left to bring next bit to MSB on subsequent iteration
            dividend_sh <= dividend_sh << 1;
            if (next_rem >= divisor_ext) begin
              rem_sh <= ($bits(next_rem) > $bits(divisor_ext) ? $bits(next_rem) : $bits(divisor_ext))'(next_rem - divisor_ext);
              // keep subtraction result
              quotient_sh <= quotient_sh << 1 | 1;
            end else begin
              rem_sh <= next_rem;
              // restore (keep shifted value)
              quotient_sh <= quotient_sh << 1;
            end
            // append 0
            cnt <= (COUNT_W > 1 ? COUNT_W : 1)'(cnt - 1);
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (start) state_next = RUN;
      end
      RUN: begin
        if (cnt == 1) state_next = DONE;
        else if (cnt != 1) state_next = RUN;
      end
      DONE: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    quotient = quotient_sh;
    remainder = WIDTH'(rem_sh);
    valid = 1'b0;
    unique case (state_r)
      IDLE: begin
      end
      RUN: begin
      end
      DONE: begin
        // Transition to DONE after the final iteration completes.
        // Use cnt==1 as the pre-iteration indicator so the final iteration
        // executes in RUN and DONE becomes active the next cycle (one-cycle pulse).
        // otherwise remain in RUN
        valid = 1'b1;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: restoring_division.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_RUN: cover property (@(posedge clk) state_r == RUN);
  _auto_reach_DONE: cover property (@(posedge clk) state_r == DONE);
  _auto_tr_IDLE_to_RUN: cover property (@(posedge clk) state_r == IDLE && state_next == RUN);
  _auto_tr_RUN_to_DONE: cover property (@(posedge clk) state_r == RUN && state_next == DONE);
  _auto_tr_RUN_to_RUN: cover property (@(posedge clk) state_r == RUN && state_next == RUN);
  _auto_tr_DONE_to_IDLE: cover property (@(posedge clk) state_r == DONE && state_next == IDLE);
  // synopsys translate_on

endmodule

// Return to IDLE unconditionally next cycle (single-cycle valid pulse)
