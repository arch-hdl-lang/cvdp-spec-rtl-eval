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
  logic [4:0] count_r;
  
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      state_r <= IDLE;
      product_r <= 1;
      count_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Ports
          // Internal registers
          // factorial accumulator
          // iteration counter
          // FSM states
          // Default comb outputs
          // IDLE: wait for start; capture input
          if (start) begin
            product_r <= 1;
            count_r <= num_in;
          end
        end
        BUSY: begin
          // BUSY: perform one multiply per cycle; stay until all iterations done
          // multiply by current count and decrement; wrapping ops keep widths steady
          product_r <= (64 > 5 ? 64 : 5)'(product_r * count_r);
          count_r <= (5 > 1 ? 5 : 1)'(count_r - 1);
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
        else if (count_r != 1) state_next = BUSY;
      end
      DONE: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    busy = 1'b0;
    done = 1'b0;
    fact = product_r;
    unique case (state_r)
      IDLE: begin
      end
      BUSY: begin
        busy = 1'b1;
      end
      DONE: begin
        // If the current counter is 1, this cycle's multiply finishes the work;
        // advance to DONE on the next cycle.
        // DONE: present result for one cycle, then return to IDLE
        done = 1'b1;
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

// return to IDLE unconditionally (one-cycle pulse)
