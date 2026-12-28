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

  logic [3:0] ST0;
  logic [3:0] ST1;
  logic [3:0] ST2;
  logic [3:0] ST3;
  logic [3:0] ST4;
  logic [3:0] ST5;
  logic [3:0] ST6;
  logic [3:0] ST7;
  logic [3:0] ST8;
  logic [3:0] ST9;
  logic [3:0] ST10;
  // ports
  // state constants
  assign ST0 = 4'd0;
  assign ST1 = 4'd1;
  assign ST2 = 4'd2;
  assign ST3 = 4'd3;
  assign ST4 = 4'd4;
  assign ST5 = 4'd5;
  assign ST6 = 4'd6;
  assign ST7 = 4'd7;
  assign ST8 = 4'd8;
  assign ST9 = 4'd9;
  assign ST10 = 4'd10;
  // defaults and registers
  // all regs reset by rst (async low)
  logic [3:0] present_state_r;
  logic [3:0] next_state_w;
  logic signed [3:0] x1_r;
  logic signed [3:0] x2_r;
  logic signed [3:0] target_r;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  // need to count up to 4 samples; 2 bits wrap at 4 and break the loop
  logic [2:0] sample_cnt;
  // combinational next-state logic
  // default hold
  // AND
  // OR
  // NAND
  // NOR
  // after the update in ST8 the counter may reach 4 -> finish
  // sequential behavior
  // state register updates and datapath
  // on reset (async low) regs will be set to 0 by their reset attribute
  // capture inputs in ST1
  // assign target depending on gate in states ST3..ST6
  // AND
  // OR
  // NAND
  // NOR
  // perform update in ST8: compute deltas and update weights/bias
  // delta_w = x * target (wrapping mul), delta_b = target
  // increment sample counter
  // clear sample counter when returning to ST0
  // outputs reflect internal registers
  assign w1 = w1_r;
  assign w2 = w2_r;
  assign bias = bias_r;
  assign present_state = present_state_r;
  assign next_state = next_state_w;
  always_comb begin
    next_state_w = present_state_r;
    unique case (present_state_r)
      ST0: begin
        if (start) begin
          next_state_w = ST1;
        end else begin
          next_state_w = ST0;
        end
      end
      ST1: begin
        next_state_w = ST2;
      end
      ST2: begin
        unique case (gate_select)
          2'd0: begin
            next_state_w = ST3;
          end
          2'd1: begin
            next_state_w = ST4;
          end
          2'd2: begin
            next_state_w = ST5;
          end
          2'd3: begin
            next_state_w = ST6;
          end
        endcase
      end
      ST3: begin
        next_state_w = ST7;
      end
      ST4: begin
        next_state_w = ST7;
      end
      ST5: begin
        next_state_w = ST7;
      end
      ST6: begin
        next_state_w = ST7;
      end
      ST7: begin
        next_state_w = ST8;
      end
      ST8: begin
        next_state_w = ST9;
      end
      ST9: begin
        if (sample_cnt == 3'd4) begin
          next_state_w = ST10;
        end else begin
          next_state_w = ST1;
        end
      end
      ST10: begin
        next_state_w = ST0;
      end
      default: begin
        next_state_w = ST0;
      end
    endcase
  end
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      bias_r <= 0;
      present_state_r <= 0;
      sample_cnt <= 0;
      target_r <= 0;
      w1_r <= 0;
      w2_r <= 0;
      x1_r <= 0;
      x2_r <= 0;
    end else begin
      present_state_r <= next_state_w;
      if (present_state_r == ST1) begin
        x1_r <= a;
        x2_r <= b;
      end
      if (present_state_r == ST3) begin
        if (x1_r == 1 && x2_r == 1) begin
          target_r <= 1;
        end else begin
          target_r <= -1;
        end
      end else if (present_state_r == ST4) begin
        if (x1_r == 1 || x2_r == 1) begin
          target_r <= 1;
        end else begin
          target_r <= -1;
        end
      end else if (present_state_r == ST5) begin
        if (x1_r == 1 && x2_r == 1) begin
          target_r <= -1;
        end else begin
          target_r <= 1;
        end
      end else if (present_state_r == ST6) begin
        if (x1_r == 1 || x2_r == 1) begin
          target_r <= -1;
        end else begin
          target_r <= 1;
        end
      end
      if (present_state_r == ST8) begin
        w1_r <= 4'(w1_r + 4'(x1_r * target_r));
        w2_r <= 4'(w2_r + 4'(x2_r * target_r));
        bias_r <= 4'(bias_r + target_r);
        sample_cnt <= (3 > 1 ? 3 : 1)'(sample_cnt + 1);
      end
      if (next_state_w == ST0) begin
        sample_cnt <= 0;
      end
    end
  end

endmodule

