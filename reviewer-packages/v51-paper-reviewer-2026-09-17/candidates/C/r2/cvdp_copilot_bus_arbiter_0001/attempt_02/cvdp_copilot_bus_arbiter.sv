// ARCH implementation of a two-master bus arbiter
// - Priority: req2 over req1 when both asserted
// - Asynchronous active-high reset
// - Registered grants updated from the computed next state
module cvdp_copilot_bus_arbiter (
  input logic reset,
  input logic clk,
  input logic req1,
  input logic req2,
  output logic grant1,
  output logic grant2
);

  // Registered outputs (match Verilog "output reg")
  // State encodings (sized literals used inline to avoid cross-width warnings)
  // State register
  logic [2:0] state;
  // Combinational next-state logic
  logic [2:0] next_state;
  always_comb begin
    // default hold
    next_state = state;
    if (state == 3'd0) begin
      // prioritize req2 when both asserted
      if (req2) begin
        next_state = 3'd2;
      end else if (req1) begin
        next_state = 3'd1;
      end else begin
        next_state = 3'd0;
      end
    end else if (state == 3'd1) begin
      // if req2 arrives, switch to GRANT_2 (higher priority)
      if (req2) begin
        next_state = 3'd2;
      end else if (!req1) begin
        // if req1 deasserts, move to CLEAR to drop grant before IDLE/other
        next_state = 3'd3;
      end else begin
        next_state = 3'd1;
      end
    end else if (state == 3'd2) begin
      // hold while req2 asserted; if req2 deasserts and req1 is
      // still active, transfer directly to GRANT_1 (no extra clear
      // cycle). Otherwise go to CLEAR to drop grants.
      if (!req2) begin
        if (req1) begin
          next_state = 3'd1;
        end else begin
          next_state = 3'd3;
        end
      end else begin
        next_state = 3'd2;
      end
    end else if (state == 3'd3) begin
      // after clearing, respond to requests (req2 still prioritized)
      if (req2) begin
        next_state = 3'd2;
      end else if (req1) begin
        next_state = 3'd1;
      end else begin
        next_state = 3'd0;
      end
    end
  end
  // Sequential update: state and registered grants update on clock edge.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      grant1 <= 0;
      grant2 <= 0;
      state <= 3'd0;
    end else begin
      state <= next_state;
      // drive grants from the *next* state as required by the spec
      grant1 <= next_state == 3'd1;
      grant2 <= next_state == 3'd2;
    end
  end

endmodule

