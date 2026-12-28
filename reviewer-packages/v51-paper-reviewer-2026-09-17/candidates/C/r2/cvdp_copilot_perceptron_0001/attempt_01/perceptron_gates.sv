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

  // Ports
  // 1-bit
  // Registered outputs (1-cycle visible)
  // Internal registers (state)
  logic signed [3:0] percep_w1_r;
  logic signed [3:0] percep_w2_r;
  logic signed [3:0] percep_bias_r;
  logic signed [3:0] prev_wt1_r;
  logic signed [3:0] prev_wt2_r;
  logic signed [3:0] prev_bias_r;
  logic [3:0] present_addr_r;
  logic [2:0] input_index_r;
  logic stop_r;
  // intermediate registers to hold calculations between micro-steps
  logic signed [3:0] y_in_r;
  logic signed [3:0] y_r;
  logic signed [3:0] target_r;
  logic signed [3:0] wt1_update_r;
  logic signed [3:0] wt2_update_r;
  logic signed [3:0] bias_update_r;
  // combinational wires (assigned inside comb)
  logic signed [3:0] o_1;
  logic signed [3:0] o_2;
  logic signed [3:0] o_3;
  logic signed [3:0] o_4;
  logic signed [3:0] selected_target;
  logic signed [7:0] x1_w;
  logic signed [7:0] x2_w;
  logic signed [7:0] w1_w;
  logic signed [7:0] w2_w;
  logic signed [7:0] b_w;
  logic signed [7:0] prod1;
  logic signed [7:0] prod2;
  logic signed [9:0] sum;
  logic signed [3:0] y_in_comb;
  logic signed [3:0] y_comb;
  logic signed [9:0] thr_w;
  logic signed [7:0] raw_wt1_up;
  logic signed [7:0] raw_wt2_up;
  logic signed [7:0] raw_bias_up;
  logic signed [3:0] wt1_update_comb;
  logic signed [3:0] wt2_update_comb;
  logic signed [3:0] bias_update_comb;
  // Combinational helpers: gate target generation and arithmetic
  always_comb begin
    // gate_target outputs for the 4 input patterns
    if (gate_select == 0) begin
      o_1 = 4'd1;
      o_2 = 4'd15;
      o_3 = 4'd15;
      o_4 = 4'd15;
    end else if (gate_select == 1) begin
      o_1 = 4'd1;
      o_2 = 4'd1;
      o_3 = 4'd1;
      o_4 = 4'd15;
    end else if (gate_select == 2) begin
      o_1 = 4'd1;
      o_2 = 4'd1;
      o_3 = 4'd1;
      o_4 = 4'd15;
    end else if (gate_select == 3) begin
      o_1 = 4'd1;
      o_2 = 4'd15;
      o_3 = 4'd15;
      o_4 = 4'd15;
    end else begin
      o_1 = 0;
      o_2 = 0;
      o_3 = 0;
      o_4 = 0;
    end
    // select target based on input_index_r (0..3)
    if (input_index_r == 0) begin
      selected_target = o_1;
    end else if (input_index_r == 1) begin
      selected_target = o_2;
    end else if (input_index_r == 2) begin
      selected_target = o_3;
    end else if (input_index_r == 3) begin
      selected_target = o_4;
    end else begin
      selected_target = 0;
    end
    // arithmetic: compute weighted sum (wide intermediate)
    // widen operands to avoid accidental narrowing during sum
    x1_w = $signed({{(8-4){x1[4-1]}}, x1});
    x2_w = $signed({{(8-4){x2[4-1]}}, x2});
    w1_w = $signed({{(8-4){percep_w1_r[4-1]}}, percep_w1_r});
    w2_w = $signed({{(8-4){percep_w2_r[4-1]}}, percep_w2_r});
    b_w = $signed({{(8-4){percep_bias_r[4-1]}}, percep_bias_r});
    prod1 = 8'(x1_w * w1_w);
    prod2 = 8'(x2_w * w2_w);
    sum = b_w + prod1 + prod2;
    // y_in is the raw summed response resized to 4 bits (keeps sign)
    y_in_comb = 4'(sum);
    // threshold compare: extend threshold to 6 for comparison
    thr_w = $signed({{(6-4){threshold[4-1]}}, threshold});
    y_comb = sum > thr_w ? 1 : sum == thr_w ? 0 : -1;
    // compute updates (apply learning_rate if enabled)
    raw_wt1_up = $signed(x1) * $signed(selected_target);
    raw_wt2_up = $signed(x2) * $signed(selected_target);
    raw_bias_up = $signed(selected_target);
    // apply learning rate (Bool) and resize to 4 bits for storage
    wt1_update_comb = learning_rate ? 4'(raw_wt1_up) : 0;
    wt2_update_comb = learning_rate ? 4'(raw_wt2_up) : 0;
    bias_update_comb = learning_rate ? 4'(raw_bias_up) : 0;
  end
  // Default clock domain for seq blocks
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      bias_update_r <= 0;
      input_index <= 0;
      input_index_r <= 0;
      percep_bias <= 0;
      percep_bias_r <= 0;
      percep_w1 <= 0;
      percep_w1_r <= 0;
      percep_w2 <= 0;
      percep_w2_r <= 0;
      present_addr <= 0;
      present_addr_r <= 0;
      prev_bias_r <= 0;
      prev_percep_bias <= 0;
      prev_percep_wt_1 <= 0;
      prev_percep_wt_2 <= 0;
      prev_wt1_r <= 0;
      prev_wt2_r <= 0;
      stop <= 1'b0;
      stop_r <= 1'b0;
      target_r <= 0;
      wt1_update_r <= 0;
      wt2_update_r <= 0;
      y <= 0;
      y_in <= 0;
      y_in_r <= 0;
      y_r <= 0;
    end else begin
      // Microcode sequencing: six actions 0..5
      if (present_addr_r == 0) begin
        // Action 0: initialize weights, bias, counters
        percep_w1_r <= 0;
        percep_w2_r <= 0;
        percep_bias_r <= 0;
        prev_wt1_r <= 0;
        prev_wt2_r <= 0;
        prev_bias_r <= 0;
        input_index_r <= 0;
        stop_r <= 1'b0;
        // move to compute
        present_addr_r <= 1;
      end else if (present_addr_r == 1) begin
        // Action 1: compute y_in and y (combinational results captured)
        y_in_r <= y_in_comb;
        y_r <= y_comb;
        present_addr_r <= 2;
      end else if (present_addr_r == 2) begin
        // Action 2: select target (combinational) and latch it
        target_r <= selected_target;
        present_addr_r <= 3;
      end else if (present_addr_r == 3) begin
        // Action 3: compute and latch weight/bias updates
        // Only update if y differs from target
        if ($signed(y_r) != $signed(target_r)) begin
          wt1_update_r <= wt1_update_comb;
          wt2_update_r <= wt2_update_comb;
          bias_update_r <= bias_update_comb;
        end else begin
          wt1_update_r <= 0;
          wt2_update_r <= 0;
          bias_update_r <= 0;
        end
        present_addr_r <= 4;
      end else if (present_addr_r == 4) begin
        // Action 4: compare current updates with previous iteration's updates
        if (wt1_update_r == prev_wt1_r && wt2_update_r == prev_wt2_r && bias_update_r == prev_bias_r) begin
          // convergence detected for this step
          stop_r <= 1'b1;
        end else begin
          // keep previous values unchanged
          prev_wt1_r <= wt1_update_r;
          prev_wt2_r <= wt2_update_r;
          prev_bias_r <= bias_update_r;
        end
        present_addr_r <= 5;
      end else if (present_addr_r == 5) begin
        // Action 5: finalize updates, apply to perceptron, and prepare next input/epoch
        // commit updates to weights/bias (wrapping by resize)
        percep_w1_r <= 4'(percep_w1_r + wt1_update_r);
        percep_w2_r <= 4'(percep_w2_r + wt2_update_r);
        percep_bias_r <= 4'(percep_bias_r + bias_update_r);
        // advance input index (0..3)
        if (input_index_r == 3) begin
          input_index_r <= 0;
        end else begin
          input_index_r <= 3'(input_index_r + 1);
        end
        // if stopped, remain in finalize state; otherwise return to compute for next pattern
        if (stop_r) begin
          present_addr_r <= 5;
        end else begin
          present_addr_r <= 1;
        end
      end else begin
        // Safety fallback: reset microcode pointer
        present_addr_r <= 0;
      end
      // Drive the registered output ports (1-cycle tap)
      percep_w1 <= percep_w1_r;
      percep_w2 <= percep_w2_r;
      percep_bias <= percep_bias_r;
      present_addr <= present_addr_r;
      stop <= stop_r;
      input_index <= input_index_r;
      y_in <= y_in_r;
      y <= y_r;
      prev_percep_wt_1 <= prev_wt1_r;
      prev_percep_wt_2 <= prev_wt2_r;
      prev_percep_bias <= prev_bias_r;
    end
  end

endmodule

