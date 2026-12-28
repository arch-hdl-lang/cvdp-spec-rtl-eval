//! ---
//! spec_md: doc/specs/factorial.md
//! tags: [factorial, fsm, arithmetic]
//! ---
//!
//! Factorial accelerator: accepts a 5-bit input and computes its 64-bit factorial
//! using an explicit 3-state FSM (IDLE, BUSY, DONE). The computation uses one
//! multiply per input value, so it takes N cycles to compute N! (0 => 0 cycles).
/// Top-level factorial FSM. Captures input on start and computes product by
/// iteratively multiplying down from N to 1. Outputs `fact` (64-bit) and a
/// one-cycle `done` pulse aligned to the final result.
module factorial (
  input logic clk,
  input logic arst_n,
  input logic [4:0] num_in,
  input logic start,
  output logic busy,
  output logic done,
  output logic [63:0] fact
);

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    BUSY = 2'd1,
    DONE = 2'd2
  } factorial_state_t;
  
  factorial_state_t state_r, state_next;
  
  logic [63:0] prod_r;
  logic [4:0] count_r;
  
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      state_r <= IDLE;
      prod_r <= 1;
      count_r <= 0;
      done <= 1'b0;
      fact <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          //! Design notes: async active-low reset, clock in SysDomain. `fact` and
          //! `done` are 1-cycle pipe_reg outputs so the result and done pulse appear
          //! together for one cycle when ready.
          // Internal datapath registers
          // capture input when start asserted
          if (start) begin
            prod_r <= 1;
            // initialize product
            count_r <= num_in;
          end
        end
        BUSY: begin
          // iteration counter
          // If input is zero we skip BUSY and go straight to DONE (0 cycles)
          // perform one multiply per cycle using current count_r
          // schedule final outputs one cycle early into pipe_reg so they
          // appear together with `done` in the next cycle (DONE).
          // Use wrapping *% operator for modular arithmetic safety.
          prod_r <= (64 > 5 ? 64 : 5)'(prod_r * count_r);
          if (count_r == 1) begin
            // last multiplication: also schedule outputs to appear next cycle
            fact <= (64 > 5 ? 64 : 5)'(prod_r * count_r);
            done <= 1'b1;
            count_r <= (5 > 1 ? 5 : 1)'(count_r - 1);
          end else begin
            count_r <= (5 > 1 ? 5 : 1)'(count_r - 1);
          end
        end
        DONE: begin
          // De-assert the one-cycle `done` on the following cycle so it is only
          // asserted for one cycle while `fact` holds the result.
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
        if (start && num_in == 0) state_next = DONE;
        else if (start && num_in != 0) state_next = BUSY;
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
  _auto_tr_IDLE_to_DONE: cover property (@(posedge clk) state_r == IDLE && state_next == DONE);
  _auto_tr_IDLE_to_BUSY: cover property (@(posedge clk) state_r == IDLE && state_next == BUSY);
  _auto_tr_BUSY_to_DONE: cover property (@(posedge clk) state_r == BUSY && state_next == DONE);
  _auto_tr_BUSY_to_BUSY: cover property (@(posedge clk) state_r == BUSY && state_next == BUSY);
  _auto_tr_DONE_to_IDLE: cover property (@(posedge clk) state_r == DONE && state_next == IDLE);
  // synopsys translate_on

endmodule

// After signalling done for one cycle return to IDLE
