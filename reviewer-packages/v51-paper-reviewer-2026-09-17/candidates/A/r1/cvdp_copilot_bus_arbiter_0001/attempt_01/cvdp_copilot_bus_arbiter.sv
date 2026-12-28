//! ---
//! spec_md: doc/specs/cvdp_copilot_bus_arbiter.md
//! tags: [arbiter, fsm, priority, bus]
//! refs: []
//! ---
//!
//! Simple 2-master bus arbiter. Prioritizes req2 over req1 and uses an
//! asynchronous active-high reset. Grants are registered outputs.
/// 2-master bus arbiter FSM.
///
/// Prioritizes req2 when both requests are asserted; uses CLEAR state to
/// deassert grants when requests drop.
module cvdp_copilot_bus_arbiter (
  input logic clk,
  input logic reset,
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
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      grant1 <= 1'b0;
      grant2 <= 1'b0;
    end else begin
      state_r <= state_next;
      // State encodings and reset state
      // Default sequential defaults: clear grants unless a state sets them.
      grant1 <= 1'b0;
      grant2 <= 1'b0;
      unique case (state_r)
        GRANT_1: begin
          // If both request, priority to req2 by checking it first
          // While in GRANT_1 assert grant1; if req2 appears, switch to GRANT_2.
          grant1 <= 1'b1;
        end
        GRANT_2: begin
          // While in GRANT_2 assert grant2; release when req2 deasserts.
          grant2 <= 1'b1;
        end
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
      end
      GRANT_2: begin
        if (!req2) state_next = CLEAR;
      end
      CLEAR: begin
        if (req2) state_next = GRANT_2;
        else if (req1) state_next = GRANT_1;
        else state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      GRANT_1: begin
      end
      GRANT_2: begin
      end
      CLEAR: begin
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
  _auto_tr_GRANT_2_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_2 && state_next == CLEAR);
  _auto_tr_CLEAR_to_GRANT_2: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_2);
  _auto_tr_CLEAR_to_GRANT_1: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_1);
  _auto_tr_CLEAR_to_IDLE: cover property (@(posedge clk) state_r == CLEAR && state_next == IDLE);
  // synopsys translate_on

endmodule

// Drive no grants here; if a request is present jump to its grant state
