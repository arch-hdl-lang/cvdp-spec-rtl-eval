//! ---
//! spec_md: doc/specs/cvdp_copilot_bus_arbiter.md
//! tags: [arbiter, bus, fsm]
//! ---
//! 2-master bus arbiter: grants access to req1 or req2; req2 has priority; asynchronous active-high reset.
/// Bus arbiter FSM: prioritizes req2 over req1. Outputs are registered and reset asynchronously.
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
  
  logic grant1_next;
  assign grant1_next = state_next == GRANT_1;
  logic grant2_next;
  assign grant2_next = state_next == GRANT_2;
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      grant1 <= 1'b0;
      grant2 <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Next-state derived grant helpers (combinational lets at FSM scope)
          grant1 <= grant1_next;
          grant2 <= grant2_next;
        end
        GRANT_1: begin
          grant1 <= grant1_next;
          grant2 <= grant2_next;
        end
        GRANT_2: begin
          grant1 <= grant1_next;
          grant2 <= grant2_next;
        end
        CLEAR: begin
          grant1 <= grant1_next;
          grant2 <= grant2_next;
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
        else if (req1 && !req2) state_next = GRANT_1;
      end
      GRANT_1: begin
        if (req2) state_next = GRANT_2;
        else if (!req1) state_next = CLEAR;
      end
      GRANT_2: begin
        if (!req2 && req1) state_next = GRANT_1;
        else if (!req2 && !req1) state_next = CLEAR;
      end
      CLEAR: begin
        if (!req1 && !req2) state_next = IDLE;
        else if (req2) state_next = GRANT_2;
        else if (req1 && !req2) state_next = GRANT_1;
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
  _auto_tr_GRANT_2_to_GRANT_1: cover property (@(posedge clk) state_r == GRANT_2 && state_next == GRANT_1);
  _auto_tr_GRANT_2_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_2 && state_next == CLEAR);
  _auto_tr_CLEAR_to_IDLE: cover property (@(posedge clk) state_r == CLEAR && state_next == IDLE);
  _auto_tr_CLEAR_to_GRANT_2: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_2);
  _auto_tr_CLEAR_to_GRANT_1: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_1);
  // synopsys translate_on

endmodule

