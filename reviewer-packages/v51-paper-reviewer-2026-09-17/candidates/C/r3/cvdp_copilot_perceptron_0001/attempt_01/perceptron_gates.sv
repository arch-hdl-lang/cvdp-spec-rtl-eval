module perceptron_gates (
  input logic clk,
  input logic rst_n,
  input logic signed [3:0] x1,
  input logic signed [3:0] x2,
  input logic learning_rate,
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

  logic signed [3:0] mul1;
  logic signed [3:0] mul2;
  logic signed [3:0] sum_raw;
  // registered outputs (1-cycle visible)
  // internal state registers
  logic [3:0] addr_r;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] b_r;
  logic stop_r;
  logic [2:0] idx_r;
  logic signed [3:0] y_in_r;
  // small-width accumulation (bipolar)
  logic signed [3:0] y_r;
  // -1,0,1
  // updates and previous-update trackers (SInt<4>)
  logic signed [3:0] wt1_update_r;
  logic signed [3:0] wt2_update_r;
  logic signed [3:0] bias_update_r;
  logic signed [3:0] prev_wt1_update_r;
  logic signed [3:0] prev_wt2_update_r;
  logic signed [3:0] prev_bias_update_r;
  // prev weights (historical snapshot)
  logic signed [3:0] prev_w1_r;
  logic signed [3:0] prev_w2_r;
  logic signed [3:0] prev_b_r;
  // Microcode sequencer: advance addr unless stopped; hold at 5 when stopped
  // hold at final microcode address when stopped
  // Combinational microcode action decoder
  // intermediate wires computed by comb
  logic signed [3:0] next_w1;
  logic signed [3:0] next_w2;
  logic signed [3:0] next_b;
  logic [2:0] next_idx;
  logic next_stop;
  logic signed [3:0] next_y_in;
  logic signed [3:0] next_y_out;
  logic signed [3:0] next_wt1_update;
  logic signed [3:0] next_wt2_update;
  logic signed [3:0] next_bias_update;
  // helper: compute raw sum in small bipolar width (inputs restricted to ±1)
  assign mul1 = 4'($signed(x1) * $signed(w1_r));
  assign mul2 = 4'($signed(x2) * $signed(w2_r));
  assign sum_raw = 4'((4'(mul1 + mul2)) + b_r);
  // target wire
  logic signed [3:0] target_w;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      addr_r <= 0;
    end else begin
      if (!rst_n) begin
        addr_r <= 0;
      end else if (!stop_r) begin
        if (addr_r == 5) begin
          addr_r <= 0;
        end else begin
          addr_r <= (4 > 1 ? 4 : 1)'(addr_r + 1);
        end
      end else begin
        addr_r <= 5;
      end
    end
  end
  always_comb begin
    // defaults
    next_w1 = w1_r;
    next_w2 = w2_r;
    next_b = b_r;
    next_idx = idx_r;
    next_stop = stop_r;
    next_y_in = y_in_r;
    next_y_out = y_r;
    next_wt1_update = 0;
    next_wt2_update = 0;
    next_bias_update = 0;
    target_w = 0;
    if (addr_r == 0) begin
      // Action 0: Initialize weights, bias, counters
      next_w1 = 0;
      next_w2 = 0;
      next_b = 0;
      next_idx = 0;
      next_stop = 1'b0;
    end else if (addr_r == 1) begin
      // Action 1: Compute y_in and y
      next_y_in = sum_raw;
      if (sum_raw > $signed(threshold)) begin
        next_y_out = 1;
      end else if (sum_raw == $signed(threshold)) begin
        next_y_out = 0;
      end else begin
        next_y_out = -1;
      end
    end else if (addr_r == 2) begin
      // Action 2: Select target based on gate_select and input_index
      if (gate_select == 0) begin
        if (idx_r == 0) begin
          target_w = 1;
        end
        if (idx_r == 1) begin
          target_w = -1;
        end
        if (idx_r == 2) begin
          target_w = -1;
        end
        if (idx_r == 3) begin
          target_w = -1;
        end
      end else if (gate_select == 1) begin
        if (idx_r == 0) begin
          target_w = 1;
        end
        if (idx_r == 1) begin
          target_w = 1;
        end
        if (idx_r == 2) begin
          target_w = 1;
        end
        if (idx_r == 3) begin
          target_w = -1;
        end
      end else if (gate_select == 2) begin
        if (idx_r == 0) begin
          target_w = 1;
        end
        if (idx_r == 1) begin
          target_w = 1;
        end
        if (idx_r == 2) begin
          target_w = 1;
        end
        if (idx_r == 3) begin
          target_w = -1;
        end
      end else begin
        // gate_select == 3
        if (idx_r == 0) begin
          target_w = 1;
        end
        if (idx_r == 1) begin
          target_w = -1;
        end
        if (idx_r == 2) begin
          target_w = -1;
        end
        if (idx_r == 3) begin
          target_w = -1;
        end
      end
    end else if (addr_r == 3) begin
      // Action 3: Compute weight/bias updates when y != target
      if (y_r != target_w) begin
        if (learning_rate) begin
          next_wt1_update = 4'($signed(x1) * $signed(target_w));
          next_wt2_update = 4'($signed(x2) * $signed(target_w));
          next_bias_update = $signed(target_w);
        end else begin
          next_wt1_update = 0;
          next_wt2_update = 0;
          next_bias_update = 0;
        end
        next_w1 = (4 > $bits(next_wt1_update) ? 4 : $bits(next_wt1_update))'(w1_r + next_wt1_update);
        next_w2 = (4 > $bits(next_wt2_update) ? 4 : $bits(next_wt2_update))'(w2_r + next_wt2_update);
        next_b = (4 > $bits(next_bias_update) ? 4 : $bits(next_bias_update))'(b_r + next_bias_update);
      end else begin
        next_wt1_update = 0;
        next_wt2_update = 0;
        next_bias_update = 0;
      end
    end else if (addr_r == 4) begin
      // Action 4: Compare current updates with previous updates for convergence
      if (wt1_update_r == prev_wt1_update_r && wt2_update_r == prev_wt2_update_r && bias_update_r == prev_bias_update_r) begin
        next_stop = 1'b1;
      end else begin
        next_stop = 1'b0;
      end
    end else if (addr_r == 5) begin
      // Action 5: Finalize updates and prepare for the next epoch
      next_idx = (3 > 1 ? 3 : 1)'(idx_r + 1);
      if (next_idx == 4) begin
        next_idx = 0;
      end
    end
  end
  // Sequential commit: write registers and outputs
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      b_r <= 0;
      bias_update_r <= 0;
      idx_r <= 0;
      input_index <= 0;
      percep_bias <= 0;
      percep_w1 <= 0;
      percep_w2 <= 0;
      present_addr <= 0;
      prev_b_r <= 0;
      prev_bias_update_r <= 0;
      prev_percep_bias <= 0;
      prev_percep_wt_1 <= 0;
      prev_percep_wt_2 <= 0;
      prev_w1_r <= 0;
      prev_w2_r <= 0;
      prev_wt1_update_r <= 0;
      prev_wt2_update_r <= 0;
      stop <= 1'b0;
      stop_r <= 1'b0;
      w1_r <= 0;
      w2_r <= 0;
      wt1_update_r <= 0;
      wt2_update_r <= 0;
      y <= 0;
      y_in <= 0;
      y_in_r <= 0;
      y_r <= 0;
    end else begin
      // commit new state values computed by comb
      // Note: keep explicit order to ensure proper sampling
      w1_r <= next_w1;
      w2_r <= next_w2;
      b_r <= next_b;
      idx_r <= next_idx;
      stop_r <= next_stop;
      // Update recorded updates only when action 3 produced them
      wt1_update_r <= next_wt1_update;
      wt2_update_r <= next_wt2_update;
      bias_update_r <= next_bias_update;
      // prev-update capture in action 5 non-stopping path
      if (addr_r == 5) begin
        // capture snapshot of current perceptron weights before finalizing
        prev_w1_r <= w1_r;
        prev_w2_r <= w2_r;
        prev_b_r <= b_r;
        // move current updates into prev updates for next comparison
        prev_wt1_update_r <= wt1_update_r;
        prev_wt2_update_r <= wt2_update_r;
        prev_bias_update_r <= bias_update_r;
      end
      // y and y_in registers update on action 1
      if (addr_r == 1) begin
        y_in_r <= next_y_in;
        // normalize y_in to ±1 for output since interface expects bipolar
        if (next_y_out > 0) begin
          y_r <= 1;
        end else if (next_y_out == 0) begin
          y_r <= 0;
        end else begin
          y_r <= -1;
        end
      end
      // present_addr driven to reflect current instruction address
      present_addr <= addr_r;
      percep_w1 <= w1_r;
      percep_w2 <= w2_r;
      percep_bias <= b_r;
      stop <= stop_r;
      input_index <= idx_r;
      // expose thresholded y as y_in port (signed 4-bit bipolar)
      y_in <= y_r;
      y <= y_r;
      prev_percep_wt_1 <= prev_w1_r;
      prev_percep_wt_2 <= prev_w2_r;
      prev_percep_bias <= prev_b_r;
    end
  end

endmodule

