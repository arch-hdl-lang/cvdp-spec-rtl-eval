//! ---
//! spec_md: doc/specs/perceptron_gates.md
//! tags: [perceptron, microcode, learning, gates]
//! ---
//!
//! Microcoded perceptron trainer for 2-input logical gates (AND/OR/NAND/NOR).
//! Executes a 6-word microprogram to compute outputs, select targets, apply
//! weight/bias updates, and detect convergence across the four input patterns.
/// Top-level microcoded perceptron trainer.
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

  logic signed [3:0] one_s;
  logic signed [3:0] zero_s;
  logic signed [3:0] neg_one_s;
  logic signed [3:0] sx1;
  logic signed [3:0] sx2;
  logic signed [3:0] sw1;
  logic signed [3:0] sw2;
  logic signed [7:0] prod1;
  logic signed [7:0] prod2;
  logic signed [8:0] prod_sum;
  logic signed [31:0] acc_comb;
  logic signed [3:0] y_comb;
  logic signed [3:0] u1_comb;
  logic signed [3:0] u2_comb;
  logic signed [3:0] ub_comb;
  // Inputs
  // Outputs
  // Internal registers: weights, bias, microcode address, control flags
  logic signed [3:0] percep_w1_r;
  logic signed [3:0] percep_w2_r;
  logic signed [3:0] percep_bias_r;
  logic signed [3:0] prev_w1_r;
  logic signed [3:0] prev_w2_r;
  logic signed [3:0] prev_bias_r;
  logic signed [3:0] wt1_update_r;
  logic signed [3:0] wt2_update_r;
  logic signed [3:0] bias_update_r;
  logic signed [31:0] y_in_r;
  // wider internal accumulator (sized for intermediate sums)
  logic signed [3:0] y_r;
  logic [3:0] addr_r;
  logic stop_r;
  logic [2:0] idx_r;
  // Small typed constants (sized signed literals) used in thresholding
  assign one_s = 4'($signed(1));
  assign zero_s = 4'($signed(0));
  assign neg_one_s = 4'($signed(-1));
  // Combinational helpers for accumulation and thresholding
  assign sx1 = x1;
  assign sx2 = x2;
  assign sw1 = percep_w1_r;
  assign sw2 = percep_w2_r;
  assign prod1 = 8'(4'(sx1 * sw1));
  assign prod2 = 8'(4'(sx2 * sw2));
  assign prod_sum = prod1 + prod2;
  assign acc_comb = 32'(32'($signed(percep_bias_r)) + 32'(prod_sum));
  assign y_comb = acc_comb > 32'($signed(threshold)) ? one_s : acc_comb == 32'($signed(threshold)) ? zero_s : neg_one_s;
  // Gate target combinational generator (simplified boolean mapping)
  logic signed [3:0] t0;
  logic signed [3:0] t1;
  logic signed [3:0] t2;
  logic signed [3:0] t3;
  // Selected target for the current input_index
  logic signed [3:0] target_sel;
  // Precompute candidate updates combinationally
  assign u1_comb = learning_rate == 1 ? 4'((4 > $bits(target_sel) ? 4 : $bits(target_sel))'(x1 * target_sel)) : 0;
  assign u2_comb = learning_rate == 1 ? 4'((4 > $bits(target_sel) ? 4 : $bits(target_sel))'(x2 * target_sel)) : 0;
  assign ub_comb = learning_rate == 1 ? target_sel : 0;
  assign t0 = 1;
  assign t1 = gate_select == 1 || gate_select == 2 ? 1 : -1;
  assign t2 = gate_select == 1 || gate_select == 2 ? 1 : -1;
  assign t3 = -1;
  always_comb begin
    case (idx_r)
      0: begin
        target_sel = t0;
      end
      1: begin
        target_sel = t1;
      end
      2: begin
        target_sel = t2;
      end
      default: begin
        target_sel = t3;
      end
    endcase
  end
  // Present the outputs combinationally from the registers
  assign percep_w1 = percep_w1_r;
  assign percep_w2 = percep_w2_r;
  assign percep_bias = percep_bias_r;
  assign present_addr = addr_r;
  assign stop = stop_r;
  assign input_index = idx_r;
  assign y_in = 4'(y_in_r);
  assign y = y_r;
  assign prev_percep_wt_1 = prev_w1_r;
  assign prev_percep_wt_2 = prev_w2_r;
  assign prev_percep_bias = prev_bias_r;
  // y_in output is a 4-bit signed view of the wider internal sum
  // Default clocked microcoded datapath
  always_ff @(posedge clk) begin
    if ((!rst_n)) begin
      addr_r <= 0;
      bias_update_r <= 0;
      idx_r <= 0;
      percep_bias_r <= 0;
      percep_w1_r <= 0;
      percep_w2_r <= 0;
      prev_bias_r <= 0;
      prev_w1_r <= 0;
      prev_w2_r <= 0;
      stop_r <= 1'b0;
      wt1_update_r <= 0;
      wt2_update_r <= 0;
      y_in_r <= 0;
      y_r <= 0;
    end else begin
      // Microcode action dispatch uses addr_r as the program counter
      // Action 0: initialize weights and bias to zero
      if (addr_r == 0) begin
        percep_w1_r <= 0;
        percep_w2_r <= 0;
        percep_bias_r <= 0;
        prev_w1_r <= 0;
        prev_w2_r <= 0;
        prev_bias_r <= 0;
        wt1_update_r <= 0;
        wt2_update_r <= 0;
        bias_update_r <= 0;
        stop_r <= 1'b0;
      end
      // Action 1: compute y_in and y (weighted sum + bias, then threshold)
      if (addr_r == 1) begin
        y_in_r <= acc_comb;
        y_r <= y_comb;
      end
      // Action 2: target already selected combinationally (target_sel) — nothing to seq-update
      if (addr_r == 2) begin
        // no sequential state change needed here; target_sel is combinational
        // keep previous update values unchanged
        wt1_update_r <= wt1_update_r;
        wt2_update_r <= wt2_update_r;
        bias_update_r <= bias_update_r;
      end
      // Action 3: compute updates when y != target
      if (addr_r == 3) begin
        if (y_r != target_sel) begin
          wt1_update_r <= u1_comb;
          wt2_update_r <= u2_comb;
          bias_update_r <= ub_comb;
        end else begin
          wt1_update_r <= 0;
          wt2_update_r <= 0;
          bias_update_r <= 0;
        end
      end
      // Action 4: compare current updates with previous iteration values — decide convergence
      if (addr_r == 4) begin
        if (wt1_update_r == prev_w1_r && wt2_update_r == prev_w2_r && bias_update_r == prev_bias_r) begin
          stop_r <= 1'b1;
        end else begin
          stop_r <= 1'b0;
          // store previous update values for next-iteration comparison
          prev_w1_r <= wt1_update_r;
          prev_w2_r <= wt2_update_r;
          prev_bias_r <= bias_update_r;
        end
      end
      // Action 5: finalize updates (apply to perceptron parameters) and advance input_index
      if (addr_r == 5) begin
        // apply updates with wrapping/resizing into 4-bit signed fields
        percep_w1_r <= 4'(4'(percep_w1_r + wt1_update_r));
        percep_w2_r <= 4'(4'(percep_w2_r + wt2_update_r));
        percep_bias_r <= 4'(4'(percep_bias_r + bias_update_r));
        // advance input index through 0..3 (one epoch = four inputs)
        if (idx_r == 3) begin
          idx_r <= 0;
        end else begin
          idx_r <= 3'(idx_r + 1);
        end
      end
      // Update microcode program counter: hold at address 5 when stopped, else step
      if (stop_r) begin
        addr_r <= 5;
      end else begin
        addr_r <= 4'(addr_r + 1);
      end
    end
  end

endmodule

