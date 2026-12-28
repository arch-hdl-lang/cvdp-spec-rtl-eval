/// Factorial FSM: accepts a 5-bit input and computes its factorial in N cycles
/// where N is the input value. Async active-low reset `arst_n`.
module factorial #(
  localparam int COUNT_W = 6
) (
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
  
  logic [COUNT_W-1:0] iter_r;
  logic [63:0] prod_r;
  
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      state_r <= IDLE;
      iter_r <= 0;
      prod_r <= 1;
      done <= 0;
      fact <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // counter width: needs to hold 0..31 -> 6 bits
          // datapath registers
          // default outputs: not busy unless BUSY state sets it
          // accept a one-cycle start pulse when not busy
          // if input is zero, skip BUSY and go to DONE next cycle; otherwise enter BUSY
          if (start) begin
            // capture inputs and initialize datapath; multiplication begins in BUSY cycles
            iter_r <= COUNT_W'(num_in);
            prod_r <= 1;
          end
        end
        BUSY: begin
          // when the iterator is 1 we perform the final multiply this cycle and move to DONE
          // compute next product and decrement iterator each cycle
          prod_r <= 64'(prod_r * 64'(iter_r));
          iter_r <= COUNT_W'((COUNT_W > 1 ? COUNT_W : 1)'(iter_r - 1));
          // on the final BUSY cycle (iter_r == 1) schedule outputs to appear next cycle
          if (iter_r == 1) begin
            fact <= 64'(prod_r * 64'(iter_r));
            done <= 1'b1;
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
        if (start && num_in == 0) state_next = DONE;
        else if (start && num_in != 0) state_next = BUSY;
      end
      BUSY: begin
        if (iter_r == 1) state_next = DONE;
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
        // single-cycle DONE state: present outputs (they were scheduled), then return to IDLE
        busy = 1'b0;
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
  _auto_tr_DONE_to_IDLE: cover property (@(posedge clk) state_r == DONE && state_next == IDLE);
  // synopsys translate_on

endmodule

