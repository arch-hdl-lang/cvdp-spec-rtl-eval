//! ---
//! spec_md: doc/specs/cvdp_copilot_bus_arbiter.md
//! tags: [arbiter, fsm, priority, bus]
//! refs: []
//! ---
//!
//! Bus arbiter module (2 masters). Prioritizes req2 over req1. Asynchronous
//! active-high reset. Registered grant outputs updated on the clock edge based
//! on the computed next_state (matches the provided Verilog timing).
/// 2-master bus arbiter implemented as a small module with explicit
/// state and next-state logic. Outputs are registered and updated from
/// the next-state value to match the reference behavior.
module cvdp_copilot_bus_arbiter #(
  localparam int IDLE = 0,
  localparam int GRANT_1 = 1,
  localparam int GRANT_2 = 2,
  localparam int CLEAR = 3
) (
  input logic reset,
  input logic clk,
  input logic req1,
  input logic req2,
  output logic grant1,
  output logic grant2
);

  logic [2:0] next_state;
  // NOTE: port order follows the specification: reset, clk, req1, req2,
  // grant1, grant2. Positional instantiation in some test harnesses relies
  // on this order, so keep reset first (async active-high) then clk.
  // State encoding (3 bits to match spec's localparam widths)
  // State register and grant registers (both reset by async active-high)
  logic [2:0] state;
  logic grant1_r;
  logic grant2_r;
  // Combinational next-state logic (driven from current state + inputs)
  // Repair hypothesis: when GRANT_2 loses req2 but req1 is still active,
  // transition directly to GRANT_1 instead of going to CLEAR. Tests expect
  // grant1 to assert in that case.
  assign next_state = state == IDLE ? req2 ? GRANT_2 : req1 ? GRANT_1 : IDLE : state == GRANT_1 ? req2 ? GRANT_2 : !req1 ? CLEAR : GRANT_1 : state == GRANT_2 ? !req2 ? req1 ? GRANT_1 : CLEAR : GRANT_2 : state == CLEAR ? req2 ? GRANT_2 : req1 ? GRANT_1 : IDLE : IDLE;
  // Modified GRANT_2 branch: prefer GRANT_1 immediately when req2 deasserts
  // and req1 remains asserted; otherwise go to CLEAR when no request.
  // Sequential state update and registered outputs update on clock edge;
  // asynchronous reset already handled by reg declarations.
  // Drive grants based on the next state (so outputs reflect the computed
  // next state in the same cycle as a standard next-state->output register).
  // Expose registered grants on the module outputs
  assign grant1 = grant1_r;
  assign grant2 = grant2_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      grant1_r <= 1'b0;
      grant2_r <= 1'b0;
      state <= IDLE;
    end else begin
      state <= next_state;
      grant1_r <= next_state == GRANT_1;
      grant2_r <= next_state == GRANT_2;
    end
  end

endmodule

