module hebb_gates #(
  localparam [2:0] ITER_MAX = 4,
  localparam [3:0] S0 = 0,
  localparam [3:0] S1 = 1,
  localparam [3:0] S2 = 2,
  localparam [3:0] S3 = 3,
  localparam [3:0] S4 = 4,
  localparam [3:0] S5 = 5,
  localparam [3:0] S6 = 6,
  localparam [3:0] S7 = 7,
  localparam [3:0] S8 = 8,
  localparam [3:0] S9 = 9,
  localparam [3:0] S10 = 10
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

  logic x1_pos;
  logic x2_pos;
  logic signed [3:0] delta_w1;
  logic signed [3:0] delta_w2;
  logic signed [3:0] delta_b;
  // Parameters
  // Ports
  // State encoding
  // Registers with asynchronous active-low reset
  logic [3:0] state_r;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  logic signed [3:0] x1_r;
  logic signed [3:0] x2_r;
  logic signed [3:0] target_r;
  logic [2:0] iter_r;
  // needs to count up to 4
  // Combinational signals
  assign present_state = state_r;
  // present_state reflects the current state register
  logic [3:0] next_state_comb;
  // Expose outputs
  assign w1 = w1_r;
  assign w2 = w2_r;
  assign bias = bias_r;
  assign next_state = next_state_comb;
  // Compute booleanized inputs (treat +1 as logic 1, anything else as 0)
  assign x1_pos = x1_r == 1;
  assign x2_pos = x2_r == 1;
  // Gate truth result (combinational helper)
  logic gate_out;
  // AND
  // OR
  // NAND
  // NOR
  // Target as bipolar SInt<4> (+1 or -1)
  logic signed [3:0] target_comb;
  // +1 as 4'b0001 reinterpreted as signed
  // -1 as 4'b1111 reinterpreted as signed
  // Deltas (wrapping arithmetic, same-width)
  assign delta_w1 = 4'(x1_r * target_r);
  assign delta_w2 = 4'(x2_r * target_r);
  assign delta_b = target_r;
  always_comb begin
    unique case (gate_select)
      0: begin
        gate_out = x1_pos && x2_pos;
      end
      1: begin
        gate_out = x1_pos || x2_pos;
      end
      2: begin
        gate_out = !(x1_pos && x2_pos);
      end
      3: begin
        gate_out = !(x1_pos || x2_pos);
      end
      default: begin
        gate_out = 1'b0;
      end
    endcase
  end
  always_comb begin
    if (gate_out) begin
      target_comb = $signed(4'd1);
    end else begin
      target_comb = $signed({4{1'd1}});
    end
  end
  // Next-state logic (combinational prediction)
  always_comb begin
    // default to avoid inferred latch when match arms don't run
    next_state_comb = S0;
    unique case (state_r)
      S0: begin
        next_state_comb = start ? S1 : S0;
      end
      S1: begin
        next_state_comb = S2;
      end
      S2: begin
        next_state_comb = S3;
      end
      S3: begin
        next_state_comb = S4;
      end
      S4: begin
        next_state_comb = S5;
      end
      S5: begin
        next_state_comb = S6;
      end
      S6: begin
        next_state_comb = S7;
      end
      S7: begin
        next_state_comb = S8;
      end
      S8: begin
        next_state_comb = S9;
      end
      S9: begin
        // loop or finish
        if (iter_r == ITER_MAX) begin
          next_state_comb = S10;
        end else begin
          next_state_comb = S1;
        end
      end
      S10: begin
        next_state_comb = S0;
      end
      default: begin
        next_state_comb = S0;
      end
    endcase
  end
  // Sequential behaviour on rising clock
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      bias_r <= 0;
      iter_r <= 0;
      state_r <= S0;
      target_r <= 0;
      w1_r <= 0;
      w2_r <= 0;
      x1_r <= 0;
      x2_r <= 0;
    end else begin
      // state register update
      state_r <= next_state_comb;
      // Capture inputs when present_state == S1
      if (state_r == S1) begin
        x1_r <= a;
        x2_r <= b;
      end
      // Assign target in S2 (use captured x1/x2 -> gate_out -> target_r)
      if (state_r == S2) begin
        target_r <= target_comb;
      end
      // In S7 compute deltas (deltas are combinationally derived from regs; nothing to do)
      // In S8 update weights and bias using wrapping arithmetic
      if (state_r == S8) begin
        w1_r <= 4'(w1_r + delta_w1);
        w2_r <= 4'(w2_r + delta_w2);
        bias_r <= 4'(bias_r + delta_b);
        // increment iteration counter (counts completed updates)
        iter_r <= (3 > 1 ? 3 : 1)'(iter_r + 1);
      end
      // When returning to S0 via S10, clear iteration counter so next batch restarts
      if (state_r == S10) begin
        iter_r <= 0;
      end
    end
  end

endmodule

