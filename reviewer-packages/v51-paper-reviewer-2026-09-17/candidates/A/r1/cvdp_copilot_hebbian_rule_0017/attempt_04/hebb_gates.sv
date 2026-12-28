//! ---
//! spec_md: doc/specs/hebb_gates.md
//! tags: [hebbian, fsm, learning, gates]
//! ---
//!
//! Moore FSM implementing a simple 2-input Hebbian training routine for four bipolar
//! samples per selected logical gate. Weights and bias are signed 4-bit modular values.
/// Top-level Hebbian training FSM (Moore). Captures inputs, selects gate target,
/// computes Hebbian deltas, updates weights/bias, and repeats for 4 samples per batch.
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
  output logic [3:0] present_state,
  output logic [3:0] next_state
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
  
  logic signed [3:0] x1_r;
  logic signed [3:0] x2_r;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  logic [2:0] sample_cnt;
  
  logic a_bin;
  assign a_bin = x1_r > 0;
  logic b_bin;
  assign b_bin = x2_r > 0;
  logic signed [3:0] target_t;
  assign target_t = 4'(gate_select == 0 ? a_bin && b_bin ? $signed(1) : -$signed(1) : gate_select == 1 ? a_bin || b_bin ? $signed(1) : -$signed(1) : gate_select == 2 ? !(a_bin && b_bin) ? $signed(1) : -$signed(1) : !(a_bin || b_bin) ? $signed(1) : -$signed(1));
  
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      state_r <= STATE_0;
      x1_r <= 0;
      x2_r <= 0;
      w1_r <= 0;
      w2_r <= 0;
      bias_r <= 0;
      sample_cnt <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_1: begin
          // active-low asynchronous reset per specification
          // Trained outputs: signed 4-bit (modular arithmetic)
          // FSM state visibility (combinational views of current & predicted next state)
          // use unsigned 4-bit to avoid signed->unsigned truncation warnings in SV
          // Internal registers and temporaries
          // sample counter: counts completed updates 0..4 (stop when == 4)
          // Combinational interpretation of bipolar inputs (for target computation)
          // Combinational target computed from registered inputs and gate_select.
          // Resize the overall conditional to 4 bits to avoid downstream width-truncation
          // warnings in Verilator.
          // Expose registered state values as outputs
          // default combinational outputs
          // State encoding: use numeric IDs 0..10 per spec
          // Reset state. Wait for start. Clear registers on entry via reset clause above.
          // Capture inputs on rising edge when previous present_state was 1
          x1_r <= a;
          x2_r <= b;
        end
        STATE_8: begin
          // States 2..6: target selection path per gate_select. Target is computed
          // combinationally from registered inputs; no separate storage required.
          // Prepare to update
          // Perform registered update on rising edge whose previous present_state was 8
          // Use combinationally computed target_t (based on x1_r/x2_r and gate_select)
          // and apply Hebbian updates. Inputs x1_r/x2_r are bipolar (-1 or +1), so
          // delta = x * t can be written as conditional negation.
          w1_r <= ((4 > $bits(x1_r > 0 ? target_t : -target_t) ? 4 : $bits(x1_r > 0 ? target_t : -target_t)))'(w1_r + (x1_r > 0 ? target_t : -target_t));
          w2_r <= ((4 > $bits(x2_r > 0 ? target_t : -target_t) ? 4 : $bits(x2_r > 0 ? target_t : -target_t)))'(w2_r + (x2_r > 0 ? target_t : -target_t));
          bias_r <= (4 > $bits(target_t) ? 4 : $bits(target_t))'(bias_r + target_t);
          // increment sample counter (saturate at 4)
          sample_cnt <= sample_cnt >= 4 ? 4 : (3 > 1 ? 3 : 1)'(sample_cnt + 1);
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
        if (sample_cnt == 4) state_next = STATE_10;
        else if (sample_cnt != 4) state_next = STATE_1;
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
    present_state = 4'($unsigned(0));
    next_state = 4'($unsigned(0));
    unique case (state_r)
      STATE_0: begin
        present_state = 4'($unsigned(0));
        next_state = start ? 4'($unsigned(1)) : 4'($unsigned(0));
      end
      STATE_1: begin
        present_state = 4'($unsigned(1));
        next_state = 4'($unsigned(2));
      end
      STATE_2: begin
        present_state = 4'($unsigned(2));
        next_state = 4'($unsigned(3));
      end
      STATE_3: begin
        present_state = 4'($unsigned(3));
        next_state = 4'($unsigned(4));
      end
      STATE_4: begin
        present_state = 4'($unsigned(4));
        next_state = 4'($unsigned(5));
      end
      STATE_5: begin
        present_state = 4'($unsigned(5));
        next_state = 4'($unsigned(6));
      end
      STATE_6: begin
        present_state = 4'($unsigned(6));
        next_state = 4'($unsigned(7));
      end
      STATE_7: begin
        present_state = 4'($unsigned(7));
        next_state = 4'($unsigned(8));
      end
      STATE_8: begin
        present_state = 4'($unsigned(8));
        next_state = 4'($unsigned(9));
      end
      STATE_9: begin
        present_state = 4'($unsigned(9));
        // if we've completed 4 samples, finish; else capture next input
        next_state = sample_cnt == 4 ? 4'($unsigned(10)) : 4'($unsigned(1));
      end
      STATE_10: begin
        // Transition based on sample count
        present_state = 4'($unsigned(10));
        next_state = 4'($unsigned(0));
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

// go back to idle to allow new batch after completion
