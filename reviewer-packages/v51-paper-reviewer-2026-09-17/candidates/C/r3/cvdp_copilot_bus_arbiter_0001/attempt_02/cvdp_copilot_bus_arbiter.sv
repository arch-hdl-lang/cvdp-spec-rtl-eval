/// Bus arbiter FSM: two requesters (req1, req2). req2 has priority when both asserted.
/// Asynchronous active-high reset. Grants are registered and follow the arbiter's next state.
module cvdp_copilot_bus_arbiter (
  input logic reset,
  input logic clk,
  input logic req1,
  input logic req2,
  output logic grant1,
  output logic grant2
);

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    GRANT_1 = 2'd1,
    GRANT_2 = 2'd2,
    CLEAR = 2'd3
  } cvdp_copilot_bus_arbiter_state_t;
  
  cvdp_copilot_bus_arbiter_state_t state_r, state_next;
  
  logic grant1_r;
  logic grant2_r;
  
  logic want_grant1;
  logic want_grant2;
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      grant1_r <= 1'b0;
      grant2_r <= 1'b0;
    end else begin
      state_r <= state_next;
      // Internal registered grant state (driven by the FSM's computed next-state behavior)
      // Combinational signals that describe the grants corresponding to the NEXT state
      // Declare FSM states and reset state
      // Default combinational values and default sequential update emitted in every state
      // Update registered grants on clock edge (async reset handled by reg declarations)
      grant1_r <= want_grant1;
      grant2_r <= want_grant2;
      unique case (state_r)
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (req2) state_next = GRANT_2;
        else if (req1) state_next = GRANT_1;
      end
      GRANT_1: begin
        if (req2) state_next = GRANT_2;
        else if (!req1) state_next = CLEAR;
        else if (req1) state_next = GRANT_1;
      end
      GRANT_2: begin
        if (!req2 && req1) state_next = GRANT_1;
        else if (!req2 && !req1) state_next = CLEAR;
        else if (req2) state_next = GRANT_2;
      end
      CLEAR: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    want_grant1 = 1'b0;
    want_grant2 = 1'b0;
    // Expose registered grants on the output ports (combinational view of the registers)
    grant1 = grant1_r;
    grant2 = grant2_r;
    unique case (state_r)
      IDLE: begin
        // Priority: req2 wins when both asserted
        if (req2) begin
          want_grant2 = 1'b1;
        end else if (req1) begin
          want_grant1 = 1'b1;
        end
      end
      GRANT_1: begin
        // If req2 asserts, move to GRANT_2 (priority). If req1 deasserts, go clear.
        if (req2) begin
          want_grant2 = 1'b1;
        end else if (req1) begin
          want_grant1 = 1'b1;
        end
      end
      GRANT_2: begin
        // stay while req1 holds
        // Stay in GRANT_2 while req2 holds.
        // If req2 deasserts and req1 is asserted, transfer grant to req1.
        // Otherwise go to CLEAR to deassert grants before returning to IDLE.
        if (req2) begin
          want_grant2 = 1'b1;
        end else if (req1) begin
          want_grant1 = 1'b1;
        end
      end
      CLEAR: begin
        // hold
        // CLEAR is an intermediate state to deassert grants before returning to IDLE.
        // no grants in CLEAR
        want_grant1 = 1'b0;
        want_grant2 = 1'b0;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_GRANT_1: cover property (@(posedge clk) state_r == GRANT_1);
  _auto_reach_GRANT_2: cover property (@(posedge clk) state_r == GRANT_2);
  _auto_reach_CLEAR: cover property (@(posedge clk) state_r == CLEAR);
  _auto_tr_IDLE_to_GRANT_2: cover property (@(posedge clk) state_r == IDLE && state_next == GRANT_2);
  _auto_tr_IDLE_to_GRANT_1: cover property (@(posedge clk) state_r == IDLE && state_next == GRANT_1);
  _auto_tr_GRANT_1_to_GRANT_2: cover property (@(posedge clk) state_r == GRANT_1 && state_next == GRANT_2);
  _auto_tr_GRANT_1_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_1 && state_next == CLEAR);
  _auto_tr_GRANT_1_to_GRANT_1: cover property (@(posedge clk) state_r == GRANT_1 && state_next == GRANT_1);
  _auto_tr_GRANT_2_to_GRANT_1: cover property (@(posedge clk) state_r == GRANT_2 && state_next == GRANT_1);
  _auto_tr_GRANT_2_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_2 && state_next == CLEAR);
  _auto_tr_GRANT_2_to_GRANT_2: cover property (@(posedge clk) state_r == GRANT_2 && state_next == GRANT_2);
  _auto_tr_CLEAR_to_IDLE: cover property (@(posedge clk) state_r == CLEAR && state_next == IDLE);
  // synopsys translate_on

endmodule

// unconditional advance to IDLE
