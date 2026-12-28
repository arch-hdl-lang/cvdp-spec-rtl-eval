/// Hebbian training FSM for two-input logical gates
/// Implements a Moore FSM that trains 4-bit signed weights (w1, w2) and bias
/// using the Hebbian rule over four bipolar samples per gate (inputs -1 or +1).
/// Reset is asynchronous active-low. The FSM exposes present_state and
/// a predicted next_state as 4-bit outputs.
module hebb_gates #(
  parameter int ITER_W = 2
) (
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
  
  logic signed [3:0] x1;
  logic signed [3:0] x2;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  logic [ITER_W-1:0] iter;
  logic signed [3:0] delta_w1_r;
  logic signed [3:0] delta_w2_r;
  logic signed [3:0] delta_b_r;
  logic signed [3:0] target_reg;
  
  logic signed [3:0] d1;
  assign d1 = 4'($signed(x1) * $signed(target_reg));
  logic signed [3:0] d2;
  assign d2 = 4'($signed(x2) * $signed(target_reg));
  logic signed [3:0] db;
  assign db = target_reg;
  
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      state_r <= STATE_0;
      x1 <= 0;
      x2 <= 0;
      w1_r <= 0;
      w2_r <= 0;
      bias_r <= 0;
      iter <= 0;
      delta_w1_r <= 0;
      delta_w2_r <= 0;
      delta_b_r <= 0;
      target_reg <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_0: begin
          // Internal datapath registers
          // sample iteration counter (0..3)
          // Deltas computed in state 7
          // helper combinational expressions (wrapped to 4-bit modular arithmetic)
          // temporary delta registers
          // target register to carry target across cycle boundary
          // Default combinational assignments applied before each state's body
          // present_state: numeric encoding of current state (direct enum-to-bits)
          // map outputs to internal regs
          // default next_state prediction: hold
          // State_0: Reset state. Initialize regs on the rising edge and wait for start.
          // ensure weights/bias/iter cleared on state 0 clock
          w1_r <= 0;
          w2_r <= 0;
          bias_r <= 0;
          iter <= 0;
          x1 <= 0;
          x2 <= 0;
          target_reg <= 0;
          delta_w1_r <= 0;
          delta_w2_r <= 0;
          delta_b_r <= 0;
        end
        STATE_1: begin
          // predict next state when start asserted
          // State_1: Capture inputs x1,x2 on clock edge; then progress to State_2.
          x1 <= a;
          x2 <= b;
        end
        STATE_6: begin
          // States 2..6: target selection path (serially traversed); final target computed in State_6
          // State_6: Determine target based on gate_select and captured inputs x1,x2
          // next will advance to compute state
          // compute and store target into target_reg on the rising edge
          if (x1 == 1 && x2 == 1) begin
            // both +1
            case (gate_select)
              0: begin
                target_reg <= 1;
              end
              1: begin
                // AND: 1
                target_reg <= 1;
              end
              2: begin
                // OR: 1
                target_reg <= -1;
              end
              3: begin
                // NAND: 0 -> -1
                target_reg <= -1;
              end
            endcase
          end else if (x1 == 1 || x2 == 1) begin
            // NOR: 0 -> -1
            // one +1, one -1
            case (gate_select)
              0: begin
                target_reg <= -1;
              end
              1: begin
                // AND
                target_reg <= 1;
              end
              2: begin
                // OR
                target_reg <= 1;
              end
              3: begin
                // NAND
                target_reg <= -1;
              end
            endcase
          end else begin
            // NOR
            // both -1
            case (gate_select)
              0: begin
                target_reg <= -1;
              end
              1: begin
                // AND
                target_reg <= -1;
              end
              2: begin
                // OR
                target_reg <= 1;
              end
              3: begin
                // NAND
                target_reg <= 1;
              end
            endcase
          end
        end
        STATE_7: begin
          // NOR
          // State_7: Compute deltas (delta_w1, delta_w2, delta_b)
          // store deltas into temp regs so update in State_8 uses them
          delta_w1_r <= d1;
          delta_w2_r <= d2;
          delta_b_r <= db;
        end
        STATE_8: begin
          // State_8: Update weights and bias using modular wrapping arithmetic
          // wrapping add (modular 4-bit signed arithmetic)
          w1_r <= 4'(w1_r + delta_w1_r);
          w2_r <= 4'(w2_r + delta_w2_r);
          bias_r <= 4'(bias_r + delta_b_r);
        end
        STATE_9: begin
          // State_9: Loop check; if not finished go to capture (State_1) else finish
          iter <= (ITER_W > 1 ? ITER_W : 1)'(iter + 1);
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
        if (iter == 3) state_next = STATE_10;
        else if (!(iter == 3)) state_next = STATE_1;
      end
      STATE_10: begin
        state_next = STATE_0;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    present_state = state_r;
    w1 = w1_r;
    w2 = w2_r;
    bias = bias_r;
    next_state = present_state;
    unique case (state_r)
      STATE_0: begin
        next_state = start ? 1 : 0;
      end
      STATE_1: begin
        next_state = 2;
      end
      STATE_2: begin
        next_state = 3;
      end
      STATE_3: begin
        next_state = 4;
      end
      STATE_4: begin
        next_state = 5;
      end
      STATE_5: begin
        next_state = 6;
      end
      STATE_6: begin
        next_state = 7;
      end
      STATE_7: begin
        next_state = 8;
      end
      STATE_8: begin
        next_state = 9;
      end
      STATE_9: begin
        // if iter reached 3 (0..3 => four samples), go to State_10 next
        if (iter == 3) begin
          next_state = 10;
        end else begin
          next_state = 1;
        end
      end
      STATE_10: begin
        // State_10: Completed batch; return to initial state (State_0)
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

