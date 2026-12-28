//! ---
//! spec_md: doc/specs/factorial.md
//! tags: [factorial, fsm, arithmetic]
//! ---
//!
//! Simple factorial accelerator: accepts a 5-bit input and computes its
//! factorial over N cycles (N = input). Outputs result and one-cycle done
//! pulse next cycle after the last multiply. Busy indicates computation in
//! progress and prevents new starts.
/// Top-level factorial module.
///
/// Implements a three-state control (IDLE, BUSY, DONE) as a small registered
/// FSM inside a module; fact and done are registered outputs (1-cycle
/// pipe_reg) so the result and done pulse appear together one cycle after
/// the final multiply.
module factorial (
  input logic clk,
  input logic arst_n,
  input logic [4:0] num_in,
  input logic start,
  output logic busy,
  output logic [63:0] fact,
  output logic done
);

  logic [63:0] next_product;
  // Busy is combinationally derived from the internal state so it reflects
  // 'BUSY' immediately after the state updates at the clock edge.
  // fact and done are registered outputs visible one cycle after assignment.
  // Internal state and datapath registers
  logic [1:0] state_r;
  logic [5:0] counter_r;
  // needs to count up to 31
  logic [63:0] product_r;
  // combinational busy from state
  assign busy = state_r == 2'd1;
  // combinational next-product helper (uses current registers)
  assign next_product = (64 > 6 ? 64 : 6)'(product_r * counter_r);
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      counter_r <= 0;
      done <= 1'b0;
      fact <= 0;
      product_r <= 1;
      state_r <= 2'd0;
    end else begin
      // IDLE: accept start when not busy
      if (state_r == 2'd0) begin
        if (start) begin
          // sample input; zero-case completes immediately (no multiplies)
          if (num_in == 0) begin
            product_r <= 1;
            // present result and one-cycle done next cycle
            fact <= 1;
            done <= 1'b1;
            state_r <= 2'd2;
          end else begin
            product_r <= 1;
            counter_r <= 6'(num_in);
            // first multiply will use counter_r
            state_r <= 2'd1;
          end
        end
      end else if (state_r == 2'd1) begin
        // compute next product = product_r * counter_r, schedule registers
        product_r <= next_product;
        counter_r <= (6 > 1 ? 6 : 1)'(counter_r - 1);
        // when counter_r == 1 this multiply finishes the sequence
        if (counter_r == 1) begin
          fact <= next_product;
          done <= 1'b1;
          state_r <= 2'd2;
        end
      end else if (state_r == 2'd2) begin
        // clear the one-cycle done pulse and go back to IDLE
        done <= 1'b0;
        state_r <= 2'd0;
      end
    end
  end

endmodule

