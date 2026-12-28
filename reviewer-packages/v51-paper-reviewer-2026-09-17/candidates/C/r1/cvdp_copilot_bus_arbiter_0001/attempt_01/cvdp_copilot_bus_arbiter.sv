/// Bus arbiter FSM: two-requester arbiter that prioritizes req2 over req1.
/// Asynchronous active-high reset. Grants are held in registers and
/// updated on the clock edge alongside the FSM.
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
  
  assign grant1 = grant1_r;
  assign grant2 = grant2_r;
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      grant1_r <= 1'b0;
      grant2_r <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Internal registers holding the output grants; reset asynchronously
          // Expose the registered grants on the output ports
          // Default comb could be used for derived signals; registers are driven in seq
          // no combinational defaults required; outputs are registered
          // Deassert grants while idle
          grant1_r <= 1'b0;
          grant2_r <= 1'b0;
        end
        GRANT_2: begin
          // Priority: req2 beats req1 when both asserted
          // Hold grant2 while req2 remains asserted
          grant1_r <= 1'b0;
          grant2_r <= 1'b1;
        end
        GRANT_1: begin
          // If req2 deasserts, move to CLEAR to deassert grants before idling or switching
          // Grant master 1 unless preempted by req2
          grant1_r <= 1'b1;
          grant2_r <= 1'b0;
        end
        CLEAR: begin
          // Preempt immediately if req2 appears; otherwise clear when req1 deasserts
          // Clear both grants while in the CLEAR state
          grant1_r <= 1'b0;
          grant2_r <= 1'b0;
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
      GRANT_2: begin
        if (!req2) state_next = CLEAR;
        else if (req2) state_next = GRANT_2;
      end
      GRANT_1: begin
        if (req2) state_next = GRANT_2;
        else if (!req1) state_next = CLEAR;
        else if (req1) state_next = GRANT_1;
      end
      CLEAR: begin
        if (req2) state_next = GRANT_2;
        else if (req1) state_next = GRANT_1;
        else if (!req1 && !req2) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      GRANT_2: begin
      end
      GRANT_1: begin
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
  _auto_tr_GRANT_2_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_2 && state_next == CLEAR);
  _auto_tr_GRANT_2_to_GRANT_2: cover property (@(posedge clk) state_r == GRANT_2 && state_next == GRANT_2);
  _auto_tr_GRANT_1_to_GRANT_2: cover property (@(posedge clk) state_r == GRANT_1 && state_next == GRANT_2);
  _auto_tr_GRANT_1_to_CLEAR: cover property (@(posedge clk) state_r == GRANT_1 && state_next == CLEAR);
  _auto_tr_GRANT_1_to_GRANT_1: cover property (@(posedge clk) state_r == GRANT_1 && state_next == GRANT_1);
  _auto_tr_CLEAR_to_GRANT_2: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_2);
  _auto_tr_CLEAR_to_GRANT_1: cover property (@(posedge clk) state_r == CLEAR && state_next == GRANT_1);
  _auto_tr_CLEAR_to_IDLE: cover property (@(posedge clk) state_r == CLEAR && state_next == IDLE);
  // synopsys translate_on

endmodule

// After clearing, if requests exist re-enter the appropriate grant state
