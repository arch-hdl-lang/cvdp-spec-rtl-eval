//! ---
//! spec_md: doc/specs/cvdp_copilot_bus_arbiter.md
//! tags: [arbiter, bus, fsm]
//! ---
//!
//! 2-master bus arbiter: grants access to req1 or req2; req2 has priority when both asserted.
/// Module: top-level bus arbiter exposing clk/reset, two request inputs, and two registered grants.
module cvdp_copilot_bus_arbiter (
  input logic reset,
  input logic clk,
  input logic req1,
  input logic req2,
  output logic grant1,
  output logic grant2
);

  logic [2:0] IDLE;
  logic [2:0] GRANT_1;
  logic [2:0] GRANT_2;
  logic [2:0] CLEAR;
  // registered (flopped) outputs with 1-cycle pipe latency; asynchronous reset deasserts them
  // state encodings (typed 3-bit lets to avoid width mismatches in generated SV)
  assign IDLE = 0;
  assign GRANT_1 = 1;
  assign GRANT_2 = 2;
  assign CLEAR = 3;
  // state register (async reset to IDLE)
  logic [2:0] state_r;
  // combinational next-state wire
  logic [2:0] next_state;
  // next-state combinational logic
  always_comb begin
    // default: hold
    next_state = state_r;
    if (state_r == IDLE) begin
      if (req2) begin
        next_state = GRANT_2;
      end else if (req1) begin
        next_state = GRANT_1;
      end
    end else if (state_r == GRANT_1) begin
      // if higher-priority req2 arrives, switch; if req1 deasserts, go to CLEAR
      if (req2) begin
        next_state = GRANT_2;
      end else if (!req1) begin
        next_state = CLEAR;
      end
    end else if (state_r == GRANT_2) begin
      // when req2 deasserts, if req1 still wants the bus grant it immediately to req1
      if (!req2) begin
        if (req1) begin
          next_state = GRANT_1;
        end else begin
          next_state = CLEAR;
        end
      end
    end else if (state_r == CLEAR) begin
      // on CLEAR, if any request reappears serve it (req2 prioritized), otherwise return to IDLE
      if (req2) begin
        next_state = GRANT_2;
      end else if (req1) begin
        next_state = GRANT_1;
      end else begin
        next_state = IDLE;
      end
    end
  end
  // sequential updates: state and registered grants
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      grant1 <= 1'b0;
      grant2 <= 1'b0;
      state_r <= IDLE;
    end else begin
      state_r <= next_state;
      // update registered outputs to reflect the decoded next_state (visible one cycle later)
      grant1 <= next_state == GRANT_1;
      grant2 <= next_state == GRANT_2;
    end
  end

endmodule

