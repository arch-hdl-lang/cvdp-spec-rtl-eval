//! ---
//! spec_md: doc/specs/perceptron_gates.md
//! tags: [perceptron, microcode, fsm, learning, gates]
//! ---
//!
//! Microcoded perceptron trainer for 2-input logical gates. 4-bit signed
//! weights/bias/inputs (bipolar ±1). Microcode ROM steps through six actions
//! per sample: init, compute, select target, compute updates, compare
//! convergence, finalize and advance.  Training stops when updates repeat.
/// Top-level microcoded perceptron trainer.
///
/// Executes a 6-word microcode sequence over provided inputs x1/x2 and a
/// gate selector; updates 4-bit signed weights and bias until convergence.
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
  output logic [0:0] stop,
  output logic [2:0] input_index,
  output logic signed [3:0] y_in,
  output logic signed [3:0] y,
  output logic signed [3:0] prev_percep_wt_1,
  output logic signed [3:0] prev_percep_wt_2,
  output logic signed [3:0] prev_percep_bias
);

  logic signed [3:0] one4;
  logic signed [3:0] zero4;
  logic signed [3:0] negone4;
  logic signed [7:0] prod1_s;
  logic signed [7:0] prod2_s;
  logic signed [7:0] sum_s;
  logic signed [3:0] y_in_comb;
  logic signed [3:0] y_next;
  logic signed [7:0] prod1;
  logic signed [7:0] prod2;
  logic signed [7:0] br;
  logic signed [7:0] lr_mask;
  // Internal registers and temporaries
  logic signed [3:0] p_w1;
  logic signed [3:0] p_w2;
  logic signed [3:0] p_b;
  // small signed constants
  logic [1-1:0] arch_idx_base_0;
  assign arch_idx_base_0 = 1;
  assign one4 = $signed({{(4-1){arch_idx_base_0[1-1]}}, arch_idx_base_0});
  logic [1-1:0] arch_idx_base_1;
  assign arch_idx_base_1 = 0;
  assign zero4 = $signed({{(4-1){arch_idx_base_1[1-1]}}, arch_idx_base_1});
  logic [1-1:0] arch_idx_base_2;
  assign arch_idx_base_2 = 0;
  logic [1-1:0] arch_idx_base_3;
  assign arch_idx_base_3 = 1;
  assign negone4 = 4'($signed({{(4-1){arch_idx_base_2[1-1]}}, arch_idx_base_2}) - $signed({{(4-1){arch_idx_base_3[1-1]}}, arch_idx_base_3}));
  logic [3:0] addr_r;
  logic [0:0] stop_r;
  logic [2:0] idx_r;
  // previous update snapshot
  logic signed [3:0] prev_w1_u;
  logic signed [3:0] prev_w2_u;
  logic signed [3:0] prev_b_u;
  // current update values (registered to observe between micro-steps)
  logic signed [3:0] w1_u_r;
  logic signed [3:0] w2_u_r;
  logic signed [3:0] b_u_r;
  // products and sum (avoid excessive widening with wrapping ops)
  assign prod1_s = $signed(p_w1) * $signed(x1);
  assign prod2_s = $signed(p_w2) * $signed(x2);
  assign sum_s = 8'((8'(prod1_s + prod2_s)) + $signed({{(8-4){p_b[4-1]}}, p_b}));
  assign y_in_comb = 4'(sum_s);
  // wires for gate targets (must be declared before instantiation)
  logic signed [3:0] t1;
  logic signed [3:0] t2;
  logic signed [3:0] t3;
  logic signed [3:0] t4;
  // Gate target instance
  // select target based on input index
  logic signed [3:0] target;
  always_comb begin
    target = '0;
    case (idx_r)
      0: target = t1;
      1: target = t2;
      2: target = t3;
      3: target = t4;
    endcase
  end
  // threshold -> y mapping: > => 1, == => 0, else => -1
  assign y_next = sum_s > $signed({{(8-4){threshold[4-1]}}, threshold}) ? one4 : sum_s == $signed({{(8-4){threshold[4-1]}}, threshold}) ? zero4 : negone4;
  // product and mask intermediates (combinational lets)
  assign prod1 = prod1_s;
  assign prod2 = prod2_s;
  assign br = $signed({{(8-4){target[4-1]}}, target});
  assign lr_mask = $signed({{(8-1){learning_rate[1-1]}}, learning_rate});
  // expose combinational y_in and y
  assign y_in = y_in_comb;
  assign y = y_next;
  // outputs mapped to regs
  assign percep_w1 = p_w1;
  assign percep_w2 = p_w2;
  assign percep_bias = p_b;
  assign present_addr = addr_r;
  assign stop = stop_r;
  assign input_index = idx_r;
  assign prev_percep_wt_1 = prev_w1_u;
  assign prev_percep_wt_2 = prev_w2_u;
  assign prev_percep_bias = prev_b_u;
  gate_target gt (
    .gate_select(gate_select),
    .o_1(t1),
    .o_2(t2),
    .o_3(t3),
    .o_4(t4)
  );
  // default clocked seq
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      addr_r <= 0;
      b_u_r <= 0;
      idx_r <= 0;
      p_b <= 0;
      p_w1 <= 0;
      p_w2 <= 0;
      prev_b_u <= 0;
      prev_w1_u <= 0;
      prev_w2_u <= 0;
      stop_r <= 0;
      w1_u_r <= 0;
      w2_u_r <= 0;
    end else begin
      // default: advance unless stopped
      if (stop_r == 1) begin
        addr_r <= addr_r;
      end else begin
        // hold
        addr_r <= (4 > 1 ? 4 : 1)'(addr_r + 1);
      end
      // Action 0: initialize weights and bias to zero
      if (addr_r == 0) begin
        p_w1 <= 0;
        p_w2 <= 0;
        p_b <= 0;
        idx_r <= 0;
        prev_w1_u <= 0;
        prev_w2_u <= 0;
        prev_b_u <= 0;
        w1_u_r <= 0;
        w2_u_r <= 0;
        b_u_r <= 0;
        stop_r <= 0;
      end
      // Action 1: compute y_in and y (combinational already computed)
      // no sequential action required
      // Action 2: select target (combinational via target let)
      // no sequential action required
      // Action 3: compute updates if y != target
      if (addr_r == 3) begin
        if (y_next != target) begin
          w1_u_r <= 4'(8'(prod1 * lr_mask));
          w2_u_r <= 4'(8'(prod2 * lr_mask));
          b_u_r <= 4'(8'(br * lr_mask));
        end else begin
          w1_u_r <= 0;
          w2_u_r <= 0;
          b_u_r <= 0;
        end
      end
      // Action 4: compare current updates to previous; if equal, stop
      if (addr_r == 4) begin
        if (w1_u_r == prev_w1_u && w2_u_r == prev_w2_u && b_u_r == prev_b_u) begin
          stop_r <= 1;
        end else begin
          prev_w1_u <= w1_u_r;
          prev_w2_u <= w2_u_r;
          prev_b_u <= b_u_r;
        end
      end
      // Action 5: finalize updates and prepare next sample
      if (addr_r == 5) begin
        p_w1 <= 4'(p_w1 + w1_u_r);
        p_w2 <= 4'(p_w2 + w2_u_r);
        p_b <= 4'(p_b + b_u_r);
        idx_r <= (3 > 1 ? 3 : 1)'(idx_r + 1);
        if (stop_r == 1) begin
          addr_r <= 5;
        end
      end
    end
  end

endmodule

/// Gate target generator module: maps gate_select to 4 signed targets
module gate_target (
  input logic [1:0] gate_select,
  output logic signed [3:0] o_1,
  output logic signed [3:0] o_2,
  output logic signed [3:0] o_3,
  output logic signed [3:0] o_4
);

  always_comb begin
    case (gate_select)
      0: o_1 = 1;
      1: o_1 = 1;
      2: o_1 = 1;
      3: o_1 = 1;
    endcase
    case (gate_select)
      0: o_2 = -1;
      1: o_2 = 1;
      2: o_2 = 1;
      3: o_2 = -1;
    endcase
    case (gate_select)
      0: o_3 = -1;
      1: o_3 = 1;
      2: o_3 = 1;
      3: o_3 = -1;
    endcase
    case (gate_select)
      0: o_4 = -1;
      1: o_4 = -1;
      2: o_4 = -1;
      3: o_4 = -1;
    endcase
  end

endmodule

