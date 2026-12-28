/// Thermostat controller FSM: automatically selects heating/cooling levels based on
/// 6-bit temperature feedback, with enable, fault latching/clear, and fan control.
/// Outputs are registered (synchronous to i_clk) and asynchronously reset by i_rst (active-low).
module thermostat (
  input logic i_clk,
  input logic i_rst,
  input logic [5:0] i_temp_feedback,
  input logic i_fan_on,
  input logic i_enable,
  input logic i_fault,
  input logic i_clr,
  output logic o_heater_full,
  output logic o_heater_medium,
  output logic o_heater_low,
  output logic o_aircon_full,
  output logic o_aircon_medium,
  output logic o_aircon_low,
  output logic o_fan,
  output logic [2:0] o_state
);

  typedef enum logic [2:0] {
    HEAT_LOW = 3'd0,
    HEAT_MED = 3'd1,
    HEAT_FULL = 3'd2,
    AMBIENT = 3'd3,
    COOL_LOW = 3'd4,
    COOL_MED = 3'd5,
    COOL_FULL = 3'd6
  } thermostat_state_t;
  
  thermostat_state_t state_r, state_next;
  
  logic fault_latched;
  
  always_ff @(posedge i_clk or negedge i_rst) begin
    if ((!i_rst)) begin
      state_r <= AMBIENT;
      fault_latched <= 1'b0;
      o_heater_full <= 1'b0;
      o_heater_medium <= 1'b0;
      o_heater_low <= 1'b0;
      o_aircon_full <= 1'b0;
      o_aircon_medium <= 1'b0;
      o_aircon_low <= 1'b0;
      o_fan <= 1'b0;
      o_state <= 3'd3;
    end else begin
      state_r <= state_next;
      // Ports
      // Registered outputs (synchronous, async reset)
      // FSM state output — registered so it updates synchronously with outputs.
      // AMBIENT on reset
      // Internal fault latch: set when i_fault asserted, cleared by i_clr at clock edge.
      // Declare states (names only). We'll drive o_state port explicitly to match required encodings.
      // Default sequential assignments (emitted before per-state seq):
      // Fault latch behavior: sticky until cleared by i_clr
      if (i_fault) begin
        fault_latched <= 1'b1;
      end else if (i_clr) begin
        fault_latched <= 1'b0;
      end
      // default: all actuator outputs off, fan off, report AMBIENT
      o_heater_full <= 1'b0;
      o_heater_medium <= 1'b0;
      o_heater_low <= 1'b0;
      o_aircon_full <= 1'b0;
      o_aircon_medium <= 1'b0;
      o_aircon_low <= 1'b0;
      o_fan <= 1'b0;
      // default visible state encoding = AMBIENT
      o_state <= 3'd3;
      unique case (state_r)
        HEAT_LOW: begin
          // Helper: a single ordered transition set repeated in every state. Priority:
          // disable -> fault -> clear -> cold checks (full, med, low) -> hot checks (full, med, low) -> ambient
          // drive outputs only when not faulted and enabled
          if (!(i_fault || fault_latched) && i_enable) begin
            o_heater_low <= 1'b1;
            // fan on if any HVAC active OR user forced fan
            o_fan <= 1'b1 || i_fan_on;
            // heater active → fan true
            o_state <= 3'd0;
          end
        end
        HEAT_MED: begin
          // HEAT_LOW
          if (!(i_fault || fault_latched) && i_enable) begin
            o_heater_medium <= 1'b1;
            o_fan <= 1'b1 || i_fan_on;
            o_state <= 3'd1;
          end
        end
        HEAT_FULL: begin
          // HEAT_MED
          if (!(i_fault || fault_latched) && i_enable) begin
            o_heater_full <= 1'b1;
            o_fan <= 1'b1 || i_fan_on;
            o_state <= 3'd2;
          end
        end
        AMBIENT: begin
          // HEAT_FULL
          if (!(i_fault || fault_latched) && i_enable) begin
            // no HVAC outputs; fan follows user request only
            o_fan <= i_fan_on;
            o_state <= 3'd3;
          end
        end
        COOL_LOW: begin
          if (!(i_fault || fault_latched) && i_enable) begin
            o_aircon_low <= 1'b1;
            o_fan <= 1'b1 || i_fan_on;
            o_state <= 3'd4;
          end
        end
        COOL_MED: begin
          if (!(i_fault || fault_latched) && i_enable) begin
            o_aircon_medium <= 1'b1;
            o_fan <= 1'b1 || i_fan_on;
            o_state <= 3'd5;
          end
        end
        COOL_FULL: begin
          if (!(i_fault || fault_latched) && i_enable) begin
            o_aircon_full <= 1'b1;
            o_fan <= 1'b1 || i_fan_on;
            o_state <= 3'd6;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      HEAT_LOW: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      HEAT_MED: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      HEAT_FULL: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      AMBIENT: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      COOL_LOW: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      COOL_MED: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      COOL_FULL: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_fault || fault_latched) state_next = AMBIENT;
        else if (i_clr) state_next = AMBIENT;
        else if (i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_temp_feedback[2]) state_next = COOL_LOW;
        else state_next = AMBIENT;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      HEAT_LOW: begin
      end
      HEAT_MED: begin
      end
      HEAT_FULL: begin
      end
      AMBIENT: begin
      end
      COOL_LOW: begin
      end
      COOL_MED: begin
      end
      COOL_FULL: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge i_clk) i_rst |-> state_r < 7)
    else $fatal(1, "FSM ILLEGAL STATE: thermostat.state_r = %0d", state_r);
  _auto_reach_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW);
  _auto_reach_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED);
  _auto_reach_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL);
  _auto_reach_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT);
  _auto_reach_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW);
  _auto_reach_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED);
  _auto_reach_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL);
  _auto_tr_HEAT_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_FULL);
  _auto_tr_HEAT_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_MED);
  _auto_tr_HEAT_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_LOW);
  _auto_tr_HEAT_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_FULL);
  _auto_tr_HEAT_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_MED);
  _auto_tr_HEAT_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_LOW);
  _auto_tr_HEAT_LOW_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_FULL);
  _auto_tr_HEAT_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_MED);
  _auto_tr_HEAT_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_LOW);
  _auto_tr_HEAT_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_FULL);
  _auto_tr_HEAT_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_MED);
  _auto_tr_HEAT_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_LOW);
  _auto_tr_HEAT_MED_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_FULL);
  _auto_tr_HEAT_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_MED);
  _auto_tr_HEAT_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_LOW);
  _auto_tr_HEAT_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_FULL);
  _auto_tr_HEAT_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_MED);
  _auto_tr_HEAT_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_LOW);
  _auto_tr_HEAT_FULL_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_FULL);
  _auto_tr_AMBIENT_to_HEAT_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_MED);
  _auto_tr_AMBIENT_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_LOW);
  _auto_tr_AMBIENT_to_COOL_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_FULL);
  _auto_tr_AMBIENT_to_COOL_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_MED);
  _auto_tr_AMBIENT_to_COOL_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_LOW);
  _auto_tr_AMBIENT_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_FULL);
  _auto_tr_COOL_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_MED);
  _auto_tr_COOL_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_LOW);
  _auto_tr_COOL_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_FULL);
  _auto_tr_COOL_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_MED);
  _auto_tr_COOL_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_LOW);
  _auto_tr_COOL_LOW_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_FULL);
  _auto_tr_COOL_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_MED);
  _auto_tr_COOL_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_LOW);
  _auto_tr_COOL_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_FULL);
  _auto_tr_COOL_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_MED);
  _auto_tr_COOL_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_LOW);
  _auto_tr_COOL_MED_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_FULL);
  _auto_tr_COOL_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_MED);
  _auto_tr_COOL_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_LOW);
  _auto_tr_COOL_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_FULL);
  _auto_tr_COOL_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_MED);
  _auto_tr_COOL_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_LOW);
  _auto_tr_COOL_FULL_to_AMBIENT_3: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  // synopsys translate_on

endmodule

