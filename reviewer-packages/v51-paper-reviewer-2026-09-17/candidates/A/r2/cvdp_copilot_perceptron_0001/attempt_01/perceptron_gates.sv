//! ---
//! spec_md: doc/specs/perceptron_gates.md
//! tags: [perceptron, microcode, training]
//! ---
//!
//! Microcoded perceptron trainer for 2-input logical gates (AND/OR/NAND/NOR).
/// Perceptron microcoded controller: cycles through micro-instructions to
/// compute outputs, select targets (by gate type and input_index), update
/// weights/bias, and detect convergence (stop).
module perceptron_gates (
  input logic clk,
  input logic rst_n,
  input logic signed [3:0] x1,
  input logic signed [3:0] x2,
  input logic [0:0] learning_rate,
  input logic signed [3:0] threshold,
  input logic [1:0] gate_select,
  output logic signed [3:0] percep_w1,
  output logic signed [3:0] percep_w2,
  output logic signed [3:0] percep_bias,
  output logic [3:0] present_addr,
  output logic stop,
  output logic [2:0] input_index,
  output logic signed [3:0] y_in,
  output logic signed [3:0] y,
  output logic signed [3:0] prev_percep_wt_1,
  output logic signed [3:0] prev_percep_wt_2,
  output logic signed [3:0] prev_percep_bias
);

  typedef enum logic [2:0] {
    ACTION0_INIT = 3'd0,
    ACTION1_COMPUTE = 3'd1,
    ACTION2_SELECT = 3'd2,
    ACTION3_UPDATE = 3'd3,
    ACTION4_COMPARE = 3'd4,
    ACTION5_FINALIZE = 3'd5
  } perceptron_gates_state_t;
  
  perceptron_gates_state_t state_r, state_next;
  
  logic signed [3:0] percep_w1_r;
  logic signed [3:0] percep_w2_r;
  logic signed [3:0] percep_bias_r;
  logic signed [3:0] prev_percep_w1_r;
  logic signed [3:0] prev_percep_w2_r;
  logic signed [3:0] prev_percep_bias_r;
  logic signed [3:0] prev_up_w1;
  logic signed [3:0] prev_up_w2;
  logic signed [3:0] prev_up_b;
  logic signed [3:0] cur_up_w1;
  logic signed [3:0] cur_up_w2;
  logic signed [3:0] cur_up_b;
  logic [3:0] addr_r;
  logic [2:0] index_r;
  logic stop_r;
  logic signed [3:0] target_r;
  
  logic signed [7:0] prod1;
  assign prod1 = 8'($signed({{(8-4){x1[4-1]}}, x1}) * $signed({{(8-4){percep_w1_r[4-1]}}, percep_w1_r}));
  logic signed [7:0] prod2;
  assign prod2 = 8'($signed({{(8-4){x2[4-1]}}, x2}) * $signed({{(8-4){percep_w2_r[4-1]}}, percep_w2_r}));
  logic signed [8:0] sum_big;
  assign sum_big = (($bits(prod1) > $bits(prod2) ? $bits(prod1) : $bits(prod2)) > 9 ? ($bits(prod1) > $bits(prod2) ? $bits(prod1) : $bits(prod2)) : 9)'((($bits(prod1) > $bits(prod2) ? $bits(prod1) : $bits(prod2))'(prod1 + prod2)) + $signed({{(9-4){percep_bias_r[4-1]}}, percep_bias_r}));
  logic signed [3:0] y_in_comb;
  assign y_in_comb = 4'(sum_big);
  logic signed [3:0] y_comb;
  assign y_comb = sum_big > $signed({{(9-4){threshold[4-1]}}, threshold}) ? 1 : sum_big < $signed({{(9-4){threshold[4-1]}}, threshold}) ? -1 : 0;
  assign y_in = y_in_comb;
  assign y = y_comb;
  assign percep_w1 = percep_w1_r;
  assign percep_w2 = percep_w2_r;
  assign percep_bias = percep_bias_r;
  assign prev_percep_wt_1 = prev_percep_w1_r;
  assign prev_percep_wt_2 = prev_percep_w2_r;
  assign prev_percep_bias = prev_percep_bias_r;
  assign present_addr = addr_r;
  assign input_index = index_r;
  assign stop = stop_r;
  
  logic signed [3:0] t1;
  logic signed [3:0] t2;
  logic signed [3:0] t3;
  logic signed [3:0] t4;
  logic signed [3:0] target_w;
  logic lr_en;
  logic signed [3:0] wt1_up_c;
  logic signed [3:0] wt2_up_c;
  logic signed [3:0] b_up_c;
  
  always_ff @(posedge clk) begin
    if ((!rst_n)) begin
      state_r <= ACTION0_INIT;
      percep_w1_r <= 0;
      percep_w2_r <= 0;
      percep_bias_r <= 0;
      prev_percep_w1_r <= 0;
      prev_percep_w2_r <= 0;
      prev_percep_bias_r <= 0;
      prev_up_w1 <= 0;
      prev_up_w2 <= 0;
      prev_up_b <= 0;
      cur_up_w1 <= 0;
      cur_up_w2 <= 0;
      cur_up_b <= 0;
      addr_r <= 0;
      index_r <= 0;
      stop_r <= 1'b0;
      target_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ACTION0_INIT: begin
          //! Microcoded FSM implementing actions 0..5 described in the spec.
          // Registers: model state and microcode pointers
          // previous-iteration weights (for output)
          // previous update values (wt updates from last iteration) used for convergence test
          // temporaries / current updates (captured in microcode steps)
          // microcode ROM address
          // input index 0..3
          // selected target for current input
          // wires for comb-assigned temporaries
          // Combinational datapath: compute perceptron sum and thresholded output
          // y_in is the modular-resized visible sum (4-bit signed as spec requires)
          // Gate target generation (combinational)
          // default targets
          // select by input_index into a wire
          // compute proposed updates (learning_rate acts as 0/1 multiplier)
          // Expose combinational outputs
          // FSM states correspond to microcode actions 0..5
          // initialize weights/regs to zero
          percep_w1_r <= 0;
          percep_w2_r <= 0;
          percep_bias_r <= 0;
          prev_up_w1 <= 0;
          prev_up_w2 <= 0;
          prev_up_b <= 0;
          cur_up_w1 <= 0;
          cur_up_w2 <= 0;
          cur_up_b <= 0;
          prev_percep_w1_r <= 0;
          prev_percep_w2_r <= 0;
          prev_percep_bias_r <= 0;
          stop_r <= 1'b0;
          addr_r <= 1;
        end
        ACTION1_COMPUTE: begin
          // proceed to compute
          // compute stage — combinational y/y_in already available; move to select
          addr_r <= 2;
        end
        ACTION2_SELECT: begin
          // select target (capture combinationally generated target into reg)
          target_r <= target_w;
          addr_r <= 3;
        end
        ACTION3_UPDATE: begin
          // capture the combinationally computed update values
          cur_up_w1 <= wt1_up_c;
          cur_up_w2 <= wt2_up_c;
          cur_up_b <= b_up_c;
          // apply updates to perceptron (wrapping add on SInt is fine via resize)
          percep_w1_r <= 4'(4'(percep_w1_r + cur_up_w1));
          percep_w2_r <= 4'(4'(percep_w2_r + cur_up_w2));
          percep_bias_r <= 4'(4'(percep_bias_r + cur_up_b));
          addr_r <= 4;
        end
        ACTION4_COMPARE: begin
          // if current updates equal previous updates, convergence for this epoch/input
          if (cur_up_w1 == prev_up_w1 && cur_up_w2 == prev_up_w2 && cur_up_b == prev_up_b) begin
            stop_r <= 1'b1;
          end else begin
            stop_r <= 1'b0;
            // record current updates as previous for next iteration
            prev_up_w1 <= cur_up_w1;
            prev_up_w2 <= cur_up_w2;
            prev_up_b <= cur_up_b;
          end
          addr_r <= 5;
        end
        ACTION5_FINALIZE: begin
          // finalize: remember previous perceptron weights and advance input index
          prev_percep_w1_r <= percep_w1_r;
          prev_percep_w2_r <= percep_w2_r;
          prev_percep_bias_r <= percep_bias_r;
          // advance input index through the 4 training patterns
          if (index_r == 3) begin
            index_r <= 0;
          end else begin
            index_r <= (3 > 1 ? 3 : 1)'(index_r + 1);
          end
          // if convergence reached, hold microcode at finalize; otherwise loop back to compute
          if (stop_r) begin
            addr_r <= 5;
          end else begin
            addr_r <= 1;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      ACTION0_INIT: begin
        state_next = ACTION1_COMPUTE;
      end
      ACTION1_COMPUTE: begin
        state_next = ACTION2_SELECT;
      end
      ACTION2_SELECT: begin
        state_next = ACTION3_UPDATE;
      end
      ACTION3_UPDATE: begin
        state_next = ACTION4_COMPARE;
      end
      ACTION4_COMPARE: begin
        state_next = ACTION5_FINALIZE;
      end
      ACTION5_FINALIZE: begin
        if (!stop_r) state_next = ACTION1_COMPUTE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    t1 = 1;
    t2 = -1;
    t3 = -1;
    t4 = -1;
    if (gate_select == 0) begin
      t1 = 1;
      t2 = -1;
      t3 = -1;
      t4 = -1;
    end else if (gate_select == 1) begin
      t1 = 1;
      t2 = 1;
      t3 = 1;
      t4 = -1;
    end else if (gate_select == 2) begin
      t1 = 1;
      t2 = 1;
      t3 = 1;
      t4 = -1;
    end else begin
      t1 = 1;
      t2 = -1;
      t3 = -1;
      t4 = -1;
    end
    target_w = index_r == 0 ? t1 : index_r == 1 ? t2 : index_r == 2 ? t3 : t4;
    lr_en = learning_rate == 1;
    wt1_up_c = lr_en ? 4'((4 > $bits(target_w) ? 4 : $bits(target_w))'(x1 * target_w)) : 0;
    wt2_up_c = lr_en ? 4'((4 > $bits(target_w) ? 4 : $bits(target_w))'(x2 * target_w)) : 0;
    b_up_c = lr_en ? 4'(target_w) : 0;
    unique case (state_r)
      ACTION0_INIT: begin
      end
      ACTION1_COMPUTE: begin
      end
      ACTION2_SELECT: begin
      end
      ACTION3_UPDATE: begin
      end
      ACTION4_COMPARE: begin
      end
      ACTION5_FINALIZE: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst_n |-> state_r < 6)
    else $fatal(1, "FSM ILLEGAL STATE: perceptron_gates.state_r = %0d", state_r);
  _auto_reach_Action0_Init: cover property (@(posedge clk) state_r == ACTION0_INIT);
  _auto_reach_Action1_Compute: cover property (@(posedge clk) state_r == ACTION1_COMPUTE);
  _auto_reach_Action2_Select: cover property (@(posedge clk) state_r == ACTION2_SELECT);
  _auto_reach_Action3_Update: cover property (@(posedge clk) state_r == ACTION3_UPDATE);
  _auto_reach_Action4_Compare: cover property (@(posedge clk) state_r == ACTION4_COMPARE);
  _auto_reach_Action5_Finalize: cover property (@(posedge clk) state_r == ACTION5_FINALIZE);
  _auto_tr_ACTION0_INIT_to_ACTION1_COMPUTE: cover property (@(posedge clk) state_r == ACTION0_INIT && state_next == ACTION1_COMPUTE);
  _auto_tr_ACTION1_COMPUTE_to_ACTION2_SELECT: cover property (@(posedge clk) state_r == ACTION1_COMPUTE && state_next == ACTION2_SELECT);
  _auto_tr_ACTION2_SELECT_to_ACTION3_UPDATE: cover property (@(posedge clk) state_r == ACTION2_SELECT && state_next == ACTION3_UPDATE);
  _auto_tr_ACTION3_UPDATE_to_ACTION4_COMPARE: cover property (@(posedge clk) state_r == ACTION3_UPDATE && state_next == ACTION4_COMPARE);
  _auto_tr_ACTION4_COMPARE_to_ACTION5_FINALIZE: cover property (@(posedge clk) state_r == ACTION4_COMPARE && state_next == ACTION5_FINALIZE);
  _auto_tr_ACTION5_FINALIZE_to_ACTION1_COMPUTE: cover property (@(posedge clk) state_r == ACTION5_FINALIZE && state_next == ACTION1_COMPUTE);
  // synopsys translate_on

endmodule

