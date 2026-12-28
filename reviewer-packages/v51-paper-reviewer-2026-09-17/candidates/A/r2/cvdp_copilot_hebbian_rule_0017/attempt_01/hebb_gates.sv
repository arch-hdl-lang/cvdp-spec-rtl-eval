//! ---
//! spec_md: doc/specs/hebb_gates.md
//! tags: [hebbian, fsm, training]
//! ---
//!
//! Moore-style training FSM that implements a simple Hebbian update rule for two bipolar
//! 4-bit inputs. The design latches inputs, selects a target (±1) using a gate function,
//! computes deltas, applies per-sample updates for four samples, and exposes trained
//! weights/bias along with present/next state numbers.
/// Top-level Hebbian training controller (Moore FSM implemented as a registered-state
/// module so numeric present_state/next_state outputs are explicit).
module hebb_gates #(
  localparam [3:0] ST_0 = 0,
  localparam [3:0] ST_1 = 1,
  localparam [3:0] ST_2 = 2,
  localparam [3:0] ST_3 = 3,
  localparam [3:0] ST_4 = 4,
  localparam [3:0] ST_5 = 5,
  localparam [3:0] ST_6 = 6,
  localparam [3:0] ST_7 = 7,
  localparam [3:0] ST_8 = 8,
  localparam [3:0] ST_9 = 9,
  localparam [3:0] ST_10 = 10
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

  // Local state encoding (numeric 4-bit states 0..10)
  // Registers and datapath
  logic [3:0] state_r;
  logic [2:0] count_r;
  // counts completed updates (0..4)
  logic signed [3:0] x1_r;
  logic signed [3:0] x2_r;
  logic [1:0] gate_sel_r;
  logic signed [3:0] w1_r;
  logic signed [3:0] w2_r;
  logic signed [3:0] bias_r;
  // Deltas are computed in ST_7 and registered there, then applied in ST_8.
  logic signed [3:0] delta_w1_r;
  logic signed [3:0] delta_w2_r;
  logic signed [3:0] delta_b_r;
  // Combinational wires
  logic a_pos;
  logic b_pos;
  logic gate_out;
  logic signed [3:0] target_val;
  logic [3:0] next_state_w;
  assign a_pos = x1_r == 1;
  assign b_pos = x2_r == 1;
  always_comb begin
    // Default next state: hold (unless overridden)
    next_state_w = state_r;
    gate_out = 1'b0;
    // gate boolean output
    case (gate_sel_r)
      0: begin
        gate_out = a_pos && b_pos;
      end
      1: begin
        gate_out = a_pos || b_pos;
      end
      2: begin
        gate_out = !(a_pos && b_pos);
      end
      3: begin
        // NAND
        gate_out = !(a_pos || b_pos);
      end
      default: begin
        // NOR
        gate_out = 1'b0;
      end
    endcase
    // target is ±1 encoded in 4-bit signed (1 or -1)
    target_val = gate_out ? 1 : -1;
    // Simple Moore next-state logic (numeric states):
    case (state_r)
      ST_0: begin
        next_state_w = start ? ST_1 : ST_0;
      end
      ST_1: begin
        next_state_w = ST_2;
      end
      ST_2: begin
        next_state_w = ST_3;
      end
      ST_3: begin
        next_state_w = ST_4;
      end
      ST_4: begin
        next_state_w = ST_5;
      end
      ST_5: begin
        next_state_w = ST_6;
      end
      ST_6: begin
        next_state_w = ST_7;
      end
      ST_7: begin
        // after walking the selection path, compute deltas
        next_state_w = ST_8;
      end
      ST_8: begin
        next_state_w = ST_9;
      end
      ST_9: begin
        next_state_w = count_r == 3 ? ST_10 : ST_1;
      end
      ST_10: begin
        next_state_w = ST_0;
      end
      default: begin
        next_state_w = state_r;
      end
    endcase
  end
  // Default sequential clock domain
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      bias_r <= 0;
      count_r <= 0;
      delta_b_r <= 0;
      delta_w1_r <= 0;
      delta_w2_r <= 0;
      gate_sel_r <= 0;
      state_r <= ST_0;
      w1_r <= 0;
      w2_r <= 0;
      x1_r <= 0;
      x2_r <= 0;
    end else begin
      // state register update
      state_r <= next_state_w;
      // Capture inputs in ST_1 (sample happens on rising edge whose previous present_state is 1)
      if (state_r == ST_1) begin
        x1_r <= a;
        x2_r <= b;
        gate_sel_r <= gate_select;
      end
      // In ST_7 compute deltas and store them into delta registers.
      if (state_r == ST_7) begin
        // delta_w = x * target  (both ±1) — use wrapping multiply to keep 4-bit signed modular arithmetic
        delta_w1_r <= (4 > $bits(target_val) ? 4 : $bits(target_val))'(x1_r * target_val);
        delta_w2_r <= (4 > $bits(target_val) ? 4 : $bits(target_val))'(x2_r * target_val);
        delta_b_r <= target_val;
      end
      // In ST_8 apply updates to weights and bias (update occurs on rising edge whose previous state is 8)
      if (state_r == ST_8) begin
        w1_r <= 4'(w1_r + delta_w1_r);
        w2_r <= 4'(w2_r + delta_w2_r);
        bias_r <= 4'(bias_r + delta_b_r);
      end
      // In ST_9 increment the sample counter
      if (state_r == ST_9) begin
        count_r <= (3 > 1 ? 3 : 1)'(count_r + 1);
      end
    end
  end
  // Drive outputs combinationally from registers
  assign w1 = w1_r;
  assign w2 = w2_r;
  assign bias = bias_r;
  assign present_state = state_r;
  assign next_state = next_state_w;

endmodule

