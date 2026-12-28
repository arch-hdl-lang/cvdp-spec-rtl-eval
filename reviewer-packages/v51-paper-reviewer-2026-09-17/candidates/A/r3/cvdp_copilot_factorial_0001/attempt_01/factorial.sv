//! ---
//! spec_md: doc/specs/factorial.md
//! tags: [factorial, fsm, math]
//! refs:
//!   - "Problem: cvdp_copilot_factorial_0001"
//! ---
//!
//! Factorial FSM top-level: captures an input N on start and computes N! by
//! iteratively multiplying down from N to 1. Produces a 64-bit `fact` result
//! and a one-cycle `done` pulse aligned to the result. Async active-low reset.
/// Factorial FSM (IDLE, BUSY, DONE). Accepts a 5-bit `num_in` and `start`.
/// `busy` is asserted while computing (combinationally in BUSY). `fact` and
/// `done` are registered outputs (1-cycle pipe_reg) and appear together when
/// computation completes.
module factorial (
  input logic clk,
  input logic arst_n,
  input logic [4:0] num_in,
  input logic start,
  output logic busy,
  output logic [63:0] fact,
  output logic done
);

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    BUSY = 2'd1,
    DONE = 2'd2
  } factorial_state_t;
  
  factorial_state_t state_r, state_next;
  
  logic [63:0] product_r;
  logic [5:0] count_r;
  
  logic [63:0] next_prod;
  assign next_prod = (64 > 6 ? 64 : 6)'(product_r * count_r);
  logic [5:0] next_count;
  assign next_count = count_r - 1;
  
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      state_r <= IDLE;
      product_r <= 1;
      count_r <= 0;
      fact <= 0;
      done <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // busy is combinational (reflects BUSY state immediately)
          // result and done are 1-cycle registered outputs so they appear together
          // datapath registers
          // holds remaining multiplicand (0..31)
          // combinational helpers (scope-level lets)
          // capture start; for N==0 schedule immediate done/result, otherwise init
          if (start) begin
            if (num_in == 0) begin
              // 0! == 1: schedule result and one-cycle done pulse
              fact <= 1;
              done <= 1'b1;
            end else begin
              product_r <= 1;
              // widen input into count_r
              count_r <= 6'(num_in);
            end
          end
        end
        BUSY: begin
          // transitions based on sampled input
          // compute next product and consume one multiplicand per cycle
          product_r <= next_prod;
          count_r <= next_count;
          // if this is the last multiplicand (count_r == 1), schedule outputs
          if (count_r == 1) begin
            fact <= next_prod;
            done <= 1'b1;
          end
        end
        DONE: begin
          // when count_r == 1 we finish this cycle and move to DONE
          // busy is false by default
          // clear the done pulse for subsequent cycles (it was visible this cycle)
          done <= 1'b0;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (start && num_in != 0) state_next = BUSY;
        else if (start && num_in == 0) state_next = DONE;
      end
      BUSY: begin
        if (count_r == 1) state_next = DONE;
        else if (!(count_r == 1)) state_next = BUSY;
      end
      DONE: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    busy = 1'b0;
    unique case (state_r)
      IDLE: begin
      end
      BUSY: begin
        busy = 1'b1;
      end
      DONE: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) arst_n |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: factorial.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_BUSY: cover property (@(posedge clk) state_r == BUSY);
  _auto_reach_DONE: cover property (@(posedge clk) state_r == DONE);
  _auto_tr_IDLE_to_BUSY: cover property (@(posedge clk) state_r == IDLE && state_next == BUSY);
  _auto_tr_IDLE_to_DONE: cover property (@(posedge clk) state_r == IDLE && state_next == DONE);
  _auto_tr_BUSY_to_DONE: cover property (@(posedge clk) state_r == BUSY && state_next == DONE);
  _auto_tr_BUSY_to_BUSY: cover property (@(posedge clk) state_r == BUSY && state_next == BUSY);
  _auto_tr_DONE_to_IDLE: cover property (@(posedge clk) state_r == DONE && state_next == IDLE);
  // synopsys translate_on

endmodule

// return to IDLE immediately to accept next input
