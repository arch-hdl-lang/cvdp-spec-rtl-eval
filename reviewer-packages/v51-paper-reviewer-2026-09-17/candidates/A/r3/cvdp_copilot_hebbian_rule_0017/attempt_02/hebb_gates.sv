//! ---
//! spec_md: doc/specs/hebb_gates.md
//! tags: [hebbian, fsm, learning, gates]
//! ---
//!
//! Moore-style Hebbian training FSM for 2-input logical gates.
//! Captures signed 4-bit bipolar inputs (-1 or +1), selects the
//! gate target, computes Hebbian deltas, updates signed 4-bit
//! weights and bias, and repeats for four samples per batch.
/// Top-level Hebbian training FSM (Moore). Implements the 11-state
/// training sequence described in the spec: reset, capture, target
/// selection (states 2..6), compute deltas, update weights, loop,
/// and finish.
module hebb_gates (
  input logic clk,
  input logic rst,
  input logic start,
  input logic signed [3:0] a,
  input logic signed [3:0] b,
  input logic [1:0] gate_select,
  output logic signed [3:0] w1,
  output logic signed [3:0] w2,
  output logic signed [3:0] bias,
  output logic signed [3:0] present_state,
  output logic signed [3:0] next_state
);

  typedef enum logic [3:0] {
    STATE_0 = 4'd0,
    STATE_1 = 4'd1,
    STATE_2 = 4'd2,
    STATE_3 = 4'd3,
    STATE_4 = 4'd4,
    STATE_5 = 4'd5,
    STATE_6 = 4'd6,
    STATE_7 = 4'd7,
    STATE_8 = 4'd8,
    STATE_9 = 4'd9,
    STATE_10 = 4'd10
  } hebb_gates_state_t;
  
  hebb_gates_state_t state_r, state_next;
  
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  logic signed [3:0] x1_r;
  logic signed [3:0] x2_r;
  logic signed [3:0] t_r;
  logic [2:0] sample_cnt;
  
  logic signed [3:0] delta_w1;
  assign delta_w1 = 4'(x1_r * t_r);
  logic signed [3:0] delta_w2;
  assign delta_w2 = 4'(x2_r * t_r);
  logic signed [3:0] delta_b;
  assign delta_b = t_r;
  
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      state_r <= STATE_0;
      w1_r <= 0;
      w2_r <= 0;
      bias_r <= 0;
      x1_r <= 0;
      x2_r <= 0;
      t_r <= 0;
      sample_cnt <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_0: begin
          // Datapath registers
          // target register (1 or -1)
          // counts 0..3 samples
          // Combinational deltas (4-bit modular arithmetic via wrapping ops)
          // Public outputs driven combinationally from regs
          // defaults for state outputs
          // State enumeration: State_0 .. State_10 (11 states)
          // Reset state: initialize weights/bias and wait for start
          // initialize on the rising edge while in State_0 (as required)
          w1_r <= 0;
          w2_r <= 0;
          bias_r <= 0;
          sample_cnt <= 0;
          x1_r <= 0;
          x2_r <= 0;
          t_r <= 0;
        end
        STATE_1: begin
          // Capture inputs on rising edge whose previous present_state was 1
          x1_r <= a;
          x2_r <= b;
        end
        STATE_2: begin
          // States 2..6: target selection path (spec allows serial or branched)
          // Compute target based on gate_select and captured x1/x2
          // Interpret bipolar inputs: +1 -> true, -1 -> false
          t_r <= gate_select == 0 && x1_r == 1 && x2_r == 1 ? 1 : gate_select == 1 && (x1_r == 1 || x2_r == 1) ? 1 : gate_select == 2 && !(x1_r == 1 && x2_r == 1) ? 1 : gate_select == 3 && !(x1_r == 1 || x2_r == 1) ? 1 : -1;
        end
        STATE_8: begin
          // AND: both +1
          // OR: any +1
          // NAND: inverse of AND
          // NOR: inverse of OR
          // Compute deltas (pure combinational, available during State_7)
          // deltas are available immediately from let bindings
          // Update weights and bias on the rising edge whose previous state is 8
          w1_r <= (4 > $bits(delta_w1) ? 4 : $bits(delta_w1))'(w1_r + delta_w1);
          w2_r <= (4 > $bits(delta_w2) ? 4 : $bits(delta_w2))'(w2_r + delta_w2);
          bias_r <= (4 > $bits(delta_b) ? 4 : $bits(delta_b))'(bias_r + delta_b);
        end
        STATE_9: begin
          // Increment sample counter and loop or finish
          // if this was the 4th sample (count == 3) go to finish, else loop to capture
          sample_cnt <= (3 > 1 ? 3 : 1)'(sample_cnt + 1);
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      STATE_0: begin
        if (start) state_next = STATE_1;
      end
      STATE_1: begin
        state_next = STATE_2;
      end
      STATE_2: begin
        state_next = STATE_3;
      end
      STATE_3: begin
        state_next = STATE_4;
      end
      STATE_4: begin
        state_next = STATE_5;
      end
      STATE_5: begin
        state_next = STATE_6;
      end
      STATE_6: begin
        state_next = STATE_7;
      end
      STATE_7: begin
        state_next = STATE_8;
      end
      STATE_8: begin
        state_next = STATE_9;
      end
      STATE_9: begin
        if (sample_cnt == 3) state_next = STATE_10;
        else if (!(sample_cnt == 3)) state_next = STATE_1;
      end
      STATE_10: begin
        state_next = STATE_0;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    w1 = w1_r;
    w2 = w2_r;
    bias = bias_r;
    present_state = 0;
    next_state = 0;
    unique case (state_r)
      STATE_0: begin
        present_state = 0;
        next_state = start ? 1 : 0;
      end
      STATE_1: begin
        present_state = 1;
        next_state = 2;
      end
      STATE_2: begin
        present_state = 2;
        next_state = 3;
      end
      STATE_3: begin
        present_state = 3;
        next_state = 4;
      end
      STATE_4: begin
        present_state = 4;
        next_state = 5;
      end
      STATE_5: begin
        present_state = 5;
        next_state = 6;
      end
      STATE_6: begin
        present_state = 6;
        next_state = 7;
      end
      STATE_7: begin
        present_state = 7;
        next_state = 8;
      end
      STATE_8: begin
        present_state = 8;
        next_state = 9;
      end
      STATE_9: begin
        present_state = 9;
        next_state = sample_cnt == 3 ? 10 : 1;
      end
      STATE_10: begin
        // transition is based on current sample_cnt in comb above
        present_state = 10;
        next_state = 0;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst |-> state_r < 11)
    else $fatal(1, "FSM ILLEGAL STATE: hebb_gates.state_r = %0d", state_r);
  _auto_reach_State_0: cover property (@(posedge clk) state_r == STATE_0);
  _auto_reach_State_1: cover property (@(posedge clk) state_r == STATE_1);
  _auto_reach_State_2: cover property (@(posedge clk) state_r == STATE_2);
  _auto_reach_State_3: cover property (@(posedge clk) state_r == STATE_3);
  _auto_reach_State_4: cover property (@(posedge clk) state_r == STATE_4);
  _auto_reach_State_5: cover property (@(posedge clk) state_r == STATE_5);
  _auto_reach_State_6: cover property (@(posedge clk) state_r == STATE_6);
  _auto_reach_State_7: cover property (@(posedge clk) state_r == STATE_7);
  _auto_reach_State_8: cover property (@(posedge clk) state_r == STATE_8);
  _auto_reach_State_9: cover property (@(posedge clk) state_r == STATE_9);
  _auto_reach_State_10: cover property (@(posedge clk) state_r == STATE_10);
  _auto_tr_STATE_0_to_STATE_1: cover property (@(posedge clk) state_r == STATE_0 && state_next == STATE_1);
  _auto_tr_STATE_1_to_STATE_2: cover property (@(posedge clk) state_r == STATE_1 && state_next == STATE_2);
  _auto_tr_STATE_2_to_STATE_3: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_3);
  _auto_tr_STATE_3_to_STATE_4: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_4);
  _auto_tr_STATE_4_to_STATE_5: cover property (@(posedge clk) state_r == STATE_4 && state_next == STATE_5);
  _auto_tr_STATE_5_to_STATE_6: cover property (@(posedge clk) state_r == STATE_5 && state_next == STATE_6);
  _auto_tr_STATE_6_to_STATE_7: cover property (@(posedge clk) state_r == STATE_6 && state_next == STATE_7);
  _auto_tr_STATE_7_to_STATE_8: cover property (@(posedge clk) state_r == STATE_7 && state_next == STATE_8);
  _auto_tr_STATE_8_to_STATE_9: cover property (@(posedge clk) state_r == STATE_8 && state_next == STATE_9);
  _auto_tr_STATE_9_to_STATE_10: cover property (@(posedge clk) state_r == STATE_9 && state_next == STATE_10);
  _auto_tr_STATE_9_to_STATE_1: cover property (@(posedge clk) state_r == STATE_9 && state_next == STATE_1);
  _auto_tr_STATE_10_to_STATE_0: cover property (@(posedge clk) state_r == STATE_10 && state_next == STATE_0);
  // synopsys translate_on

endmodule

// finalization: stay here one cycle then return to State_0
