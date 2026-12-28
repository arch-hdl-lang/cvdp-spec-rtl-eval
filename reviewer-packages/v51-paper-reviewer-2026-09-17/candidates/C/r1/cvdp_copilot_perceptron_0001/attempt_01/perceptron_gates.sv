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

  // internal regs and defaults (all reset via rst_n active-low)
  logic [3:0] present_addr_r;
  logic signed [3:0] percep_w1_r;
  logic signed [3:0] percep_w2_r;
  logic signed [3:0] percep_bias_r;
  logic [2:0] input_index_r;
  logic stop_r;
  // datapath temporaries and history
  logic signed [3:0] y_in_r;
  logic signed [3:0] y_r;
  logic signed [3:0] target_r;
  logic signed [3:0] wt1_update_r;
  logic signed [3:0] wt2_update_r;
  logic signed [3:0] bias_update_r;
  logic signed [3:0] prev_wt1_update_r;
  logic signed [3:0] prev_wt2_update_r;
  logic signed [3:0] prev_bias_update_r;
  // combinational view outputs
  assign percep_w1 = percep_w1_r;
  assign percep_w2 = percep_w2_r;
  assign percep_bias = percep_bias_r;
  assign present_addr = present_addr_r;
  assign stop = stop_r;
  assign input_index = input_index_r;
  assign y_in = y_in_r;
  assign y = y_r;
  assign prev_percep_wt_1 = prev_wt1_update_r;
  assign prev_percep_wt_2 = prev_wt2_update_r;
  assign prev_percep_bias = prev_bias_update_r;
  // instantiate gate target generator
  // wires to receive gate targets
  logic signed [3:0] _gt_o1;
  logic signed [3:0] _gt_o2;
  logic signed [3:0] _gt_o3;
  logic signed [3:0] _gt_o4;
  // combinational helpers (kept at module scope)
  logic signed [7:0] mul1;
  logic signed [7:0] mul2;
  logic signed [7:0] bias_ext;
  logic signed [7:0] sum8;
  logic signed [7:0] thr_ext;
  logic signed [3:0] prod1;
  logic signed [3:0] prod2;
  gate_target gt (
    .gate_select(gate_select),
    .o_1(_gt_o1),
    .o_2(_gt_o2),
    .o_3(_gt_o3),
    .o_4(_gt_o4)
  );
  assign mul1 = $signed(percep_w1_r) * $signed(x1);
  assign mul2 = $signed(percep_w2_r) * $signed(x2);
  assign bias_ext = $signed({{(8-4){percep_bias_r[4-1]}}, percep_bias_r});
  assign sum8 = (($bits(bias_ext) > $bits(mul1) ? $bits(bias_ext) : $bits(mul1)) > $bits(mul2) ? ($bits(bias_ext) > $bits(mul1) ? $bits(bias_ext) : $bits(mul1)) : $bits(mul2))'((($bits(bias_ext) > $bits(mul1) ? $bits(bias_ext) : $bits(mul1))'(bias_ext + mul1)) + mul2);
  assign thr_ext = $signed({{(8-4){threshold[4-1]}}, threshold});
  assign prod1 = 4'($signed(x1) * $signed(target_r));
  assign prod2 = 4'($signed(x2) * $signed(target_r));
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      bias_update_r <= 0;
      input_index_r <= 0;
      percep_bias_r <= 0;
      percep_w1_r <= 0;
      percep_w2_r <= 0;
      present_addr_r <= 0;
      prev_bias_update_r <= 0;
      prev_wt1_update_r <= 0;
      prev_wt2_update_r <= 0;
      stop_r <= 0;
      target_r <= 0;
      wt1_update_r <= 0;
      wt2_update_r <= 0;
      y_in_r <= 0;
      y_r <= 0;
    end else begin
      // advance microcode address unless stopped
      if (!stop_r) begin
        if (present_addr_r == 4'd5) begin
          present_addr_r <= present_addr_r;
        end else begin
          // hold at FINAL until stopped
          present_addr_r <= (4 > 1 ? 4 : 1)'(present_addr_r + 1);
        end
      end
      // microcoded actions (expanded if/elsif for clarity)
      if (present_addr_r == 0) begin
        // Action 0: Initialize
        percep_w1_r <= 0;
        percep_w2_r <= 0;
        percep_bias_r <= 0;
        prev_wt1_update_r <= 0;
        prev_wt2_update_r <= 0;
        prev_bias_update_r <= 0;
        wt1_update_r <= 0;
        wt2_update_r <= 0;
        bias_update_r <= 0;
        input_index_r <= 0;
        stop_r <= 1'b0;
        y_in_r <= 0;
        y_r <= 0;
      end else if (present_addr_r == 1) begin
        // Action 1: compute y_in and y (use comb helpers)
        y_in_r <= 4'(sum8);
        if (sum8 > thr_ext) begin
          y_r <= 1;
        end else if (sum8 == thr_ext) begin
          y_r <= 0;
        end else begin
          y_r <= -1;
        end
      end else if (present_addr_r == 2) begin
        // Action 2: select target based on input_index
        if (input_index_r == 0) begin
          target_r <= _gt_o1;
        end else if (input_index_r == 1) begin
          target_r <= _gt_o2;
        end else if (input_index_r == 2) begin
          target_r <= _gt_o3;
        end else begin
          target_r <= _gt_o4;
        end
      end else if (present_addr_r == 3) begin
        // Action 3: compute weight/bias updates if y != target
        if (y_r != target_r) begin
          wt1_update_r <= learning_rate ? 4'(prod1) : 0;
          wt2_update_r <= learning_rate ? 4'(prod2) : 0;
          bias_update_r <= learning_rate ? target_r : 0;
        end else begin
          wt1_update_r <= 0;
          wt2_update_r <= 0;
          bias_update_r <= 0;
        end
      end else if (present_addr_r == 4) begin
        // Action 4: compare current updates with previous iteration values
        if (wt1_update_r == prev_wt1_update_r && wt2_update_r == prev_wt2_update_r && bias_update_r == prev_bias_update_r) begin
          stop_r <= 1'b1;
        end else begin
          prev_wt1_update_r <= wt1_update_r;
          prev_wt2_update_r <= wt2_update_r;
          prev_bias_update_r <= bias_update_r;
        end
      end else if (present_addr_r == 5) begin
        // Action 5: finalize updates and prepare next input
        // apply updates (wrapping add to keep within 4-bit SInt range)
        percep_w1_r <= 4'(4'($signed(percep_w1_r) + $signed(wt1_update_r)));
        percep_w2_r <= 4'(4'($signed(percep_w2_r) + $signed(wt2_update_r)));
        percep_bias_r <= 4'(4'($signed(percep_bias_r) + $signed(bias_update_r)));
        // advance input index mod 4
        if (input_index_r == 3) begin
          input_index_r <= 0;
        end else begin
          input_index_r <= (3 > 1 ? 3 : 1)'(input_index_r + 1);
        end
      end
    end
  end

endmodule

// Gate target submodule: maps gate_select to four target values
module gate_target (
  input logic [1:0] gate_select,
  output logic signed [3:0] o_1,
  output logic signed [3:0] o_2,
  output logic signed [3:0] o_3,
  output logic signed [3:0] o_4
);

  always_comb begin
    // assign each output from a small match so each arm is a single statement
    unique case (gate_select)
      0: begin
        o_1 = 1;
      end
      1: begin
        o_1 = 1;
      end
      2: begin
        o_1 = 1;
      end
      default: begin
        o_1 = 1;
      end
    endcase
    unique case (gate_select)
      0: begin
        o_2 = -1;
      end
      1: begin
        o_2 = 1;
      end
      2: begin
        o_2 = 1;
      end
      default: begin
        o_2 = -1;
      end
    endcase
    unique case (gate_select)
      0: begin
        o_3 = -1;
      end
      1: begin
        o_3 = 1;
      end
      2: begin
        o_3 = 1;
      end
      default: begin
        o_3 = -1;
      end
    endcase
    unique case (gate_select)
      0: begin
        o_4 = -1;
      end
      1: begin
        o_4 = -1;
      end
      2: begin
        o_4 = -1;
      end
      default: begin
        o_4 = -1;
      end
    endcase
  end

endmodule

