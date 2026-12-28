// perceptron_gates.sv
/* verilator lint_off DECLFILENAME */
module gate_target (
  input logic [1:0] gate_select,
  output logic signed [3:0] o_1, o_2, o_3, o_4
);
  always_comb begin
    case (gate_select)
      2'b00: begin // AND
        o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
      end
      2'b01: begin // OR
        o_1 = 4'sd1; o_2 = 4'sd1; o_3 = 4'sd1; o_4 = -4'sd1;
      end
      2'b10: begin // NAND (spec given same as OR?) follow spec
        o_1 = 4'sd1; o_2 = 4'sd1; o_3 = 4'sd1; o_4 = -4'sd1;
      end
      2'b11: begin // NOR
        o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
      end
      default: begin
        o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
      end
    endcase
  end
endmodule
/* verilator lint_on DECLFILENAME */

module perceptron_gates (
  input  logic clk,
  input  logic rst_n,
  input  logic signed [3:0] x1,
  input  logic signed [3:0] x2,
  input  logic learning_rate,
  input  logic signed [3:0] threshold,
  input  logic [1:0] gate_select,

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

  // Internal regs
  logic [2:0] idx;
  logic [2:0] addr;
  logic signed [3:0] w1, w2, bias;
  logic signed [3:0] prev_w1, prev_w2, prev_bias;

  logic signed [3:0] target;

  logic signed [7:0] prod1, prod2;
  logic signed [8:0] sum; // bias + prod1 + prod2
  logic signed [3:0] y_in_local;
  logic signed [3:0] y_local;

  // updates
  logic signed [3:0] wt1_update, wt2_update, bias_update;
  logic signed [3:0] prev_wt1_update, prev_wt2_update, prev_bias_update;

  // instantiate gate target
  logic signed [3:0] o1,o2,o3,o4;
  gate_target gt(.gate_select(gate_select), .o_1(o1), .o_2(o2), .o_3(o3), .o_4(o4));

  // present_addr output mapping
  assign present_addr = {1'b0, addr}; // addr is 3-bit but present_addr declared 4-bit

  // expose weights
  assign percep_w1 = w1;
  assign percep_w2 = w2;
  assign percep_bias = bias;
  assign input_index = idx;
  assign prev_percep_wt_1 = prev_w1;
  assign prev_percep_wt_2 = prev_w2;
  assign prev_percep_bias = prev_bias;

  // compute products combinationally
  always_comb begin
    prod1 = x1 * w1; // 4x4 -> 8 bits
    prod2 = x2 * w2;
    sum = $signed(prod1) + $signed(prod2) + $signed({{5{bias[3]}}, bias});
    // y_in_local clamp to -1/0/1 based on sum sign
    if (sum > 0)
      y_in_local = 4'sd1;
    else if (sum < 0)
      y_in_local = -4'sd1;
    else
      y_in_local = 4'sd0;

    // threshold compare uses full sum vs threshold
    // sign-extend threshold to compare with sum (9 bits)
    if (sum > $signed({{5{threshold[3]}}, threshold}))
      y_local = 4'sd1;
    else if (sum == $signed({{5{threshold[3]}}, threshold}))
      y_local = 4'sd0;
    else
      y_local = -4'sd1;
  end

  // map y_in,y outputs
  assign y_in = y_in_local;
  assign y = y_local;

  // microcode actions 0..5 sequential
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      addr <= 3'd0;
      idx <= 3'd0;
      w1 <= 4'sd0; w2 <= 4'sd0; bias <= 4'sd0;
      prev_w1 <= 4'sd0; prev_w2 <= 4'sd0; prev_bias <= 4'sd0;
      prev_wt1_update <= 4'sd0; prev_wt2_update <= 4'sd0; prev_bias_update <= 4'sd0;
      wt1_update <= 4'sd0; wt2_update <= 4'sd0; bias_update <= 4'sd0;
      stop <= 1'b0;
    end else begin
      if (!stop) begin
        case (addr)
          3'd0: begin // Action 0: initialize weights and bias to zero
            w1 <= 4'sd0; w2 <= 4'sd0; bias <= 4'sd0;
            prev_w1 <= 4'sd0; prev_w2 <= 4'sd0; prev_bias <= 4'sd0;
            prev_wt1_update <= 4'sd0; prev_wt2_update <= 4'sd0; prev_bias_update <= 4'sd0;
          end
          3'd1: begin // Action 1: compute y_in and y (combinational already computed)
            // nothing sequential here
          end
          3'd2: begin // Action 2: select target based on idx
            case (idx)
              3'd0: target <= o1;
              3'd1: target <= o2;
              3'd2: target <= o3;
              3'd3: target <= o4;
              default: target <= o1;
            endcase
          end
          3'd3: begin // Action 3: update weights and bias if y != target
            if (y_local != target) begin
              // learning_rate 1-bit: if 1 apply, else zero updates
              if (learning_rate) begin
                wt1_update <= x1 * target; // x1 and target are -1 or 1 or 0
                wt2_update <= x2 * target;
                bias_update <= {3'b000, learning_rate} * target; // lr * target
              end else begin
                wt1_update <= 4'sd0;
                wt2_update <= 4'sd0;
                bias_update <= 4'sd0;
              end
              // apply updates
              w1 <= w1 + wt1_update;
              w2 <= w2 + wt2_update;
              bias <= bias + bias_update;
            end else begin
              wt1_update <= 4'sd0; wt2_update <= 4'sd0; bias_update <= 4'sd0;
            end
          end
          3'd4: begin // Action 4: compare current updates with previous updates
            if ((wt1_update == prev_wt1_update) && (wt2_update == prev_wt2_update) && (bias_update == prev_bias_update)) begin
              stop <= 1'b1;
            end else begin
              stop <= 1'b0;
              prev_wt1_update <= wt1_update;
              prev_wt2_update <= wt2_update;
              prev_bias_update <= bias_update;
            end
          end
          3'd5: begin // Action 5: finalize updates and prepare for next epoch
            prev_w1 <= w1; prev_w2 <= w2; prev_bias <= bias;
            // advance input index
            if (idx == 3'd3)
              idx <= 3'd0;
            else
              idx <= idx + 3'd1;
          end
          default: begin end
        endcase
        // increment microcode address
        if (addr == 3'd5)
          addr <= 3'd0;
        else
          addr <= addr + 3'd1;
      end else begin
        // stopped: freeze at action 5 (addr=5)
        addr <= addr;
      end
    end
  end

endmodule
