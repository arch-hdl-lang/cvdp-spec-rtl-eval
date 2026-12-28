//! ---
//! spec_md: doc/specs/thermostat.md
//! tags: [thermostat, fsm, control]
//! ---
//!
//! Thermostat controller FSM: switches between heating and cooling levels
//! based on prioritized temperature feedback, with enable and fault overrides.
/// Thermostat FSM: HEAT_LOW, HEAT_MED, HEAT_FULL, AMBIENT, COOL_LOW, COOL_MED, COOL_FULL.
/// Prioritized temperature-driven transitions; fault latching and enable override.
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
  
  logic fault_active;
  
  logic next_heater_full;
  logic next_heater_medium;
  logic next_heater_low;
  logic next_aircon_full;
  logic next_aircon_medium;
  logic next_aircon_low;
  logic next_fan_req;
  logic [2:0] next_state_code;
  
  always_ff @(posedge i_clk or negedge i_rst) begin
    if ((!i_rst)) begin
      state_r <= AMBIENT;
      fault_active <= 0;
      o_heater_full <= 0;
      o_heater_medium <= 0;
      o_heater_low <= 0;
      o_aircon_full <= 0;
      o_aircon_medium <= 0;
      o_aircon_low <= 0;
      o_fan <= 0;
      o_state <= 3;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        HEAT_LOW: begin
          // [5]=full_cold ... [0]=full_hot
          // 3-bit state output: encodings per spec
          // AMBIENT = 3
          // Latched fault: once asserted stays until cleared by i_clr (sampled on rising clock)
          // Declare combinational wires for next-output generation
          // State list and reset state
          // Default combinational values (overridden by each state body)
          // AMBIENT
          // Helper: extract bits (indexed constants are legal here)
          // mapping: [5]=full_cold, [4]=medium_cold, [3]=low_cold, [2]=low_hot, [1]=medium_hot, [0]=full_hot
          // HEAT_LOW = 3'b000
          // Transitions: priority cold (full→med→low), then hot (full→med→low), then ambient.
          // clear forces return-to-ambient on next clock
          // disable forces ambient
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        HEAT_MED: begin
          // HEAT_MED = 3'b001
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        HEAT_FULL: begin
          // HEAT_FULL = 3'b010
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        AMBIENT: begin
          // all heater/aircon outputs false
          // AMBIENT = 3'b011
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        COOL_LOW: begin
          // COOL_LOW = 3'b100
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        COOL_MED: begin
          // COOL_MED = 3'b101
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
          end
        end
        COOL_FULL: begin
          // COOL_FULL = 3'b110
          if (i_fault) begin
            fault_active <= 1'b1;
          end else if (i_clr) begin
            fault_active <= 1'b0;
          end
          if (fault_active || !i_enable) begin
            o_heater_full <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low <= 1'b0;
            o_aircon_full <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low <= 1'b0;
            o_fan <= 1'b0;
            o_state <= 3;
          end else begin
            o_heater_full <= next_heater_full;
            o_heater_medium <= next_heater_medium;
            o_heater_low <= next_heater_low;
            o_aircon_full <= next_aircon_full;
            o_aircon_medium <= next_aircon_medium;
            o_aircon_low <= next_aircon_low;
            o_fan <= next_fan_req || i_fan_on;
            o_state <= next_state_code;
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
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      HEAT_MED: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      HEAT_FULL: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      AMBIENT: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
      end
      COOL_LOW: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      COOL_MED: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      COOL_FULL: begin
        if (i_enable && !fault_active && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (i_enable && !fault_active && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (i_enable && !fault_active && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (i_enable && !fault_active && i_temp_feedback[1]) state_next = COOL_MED;
        else if (i_enable && !fault_active && i_temp_feedback[2]) state_next = COOL_LOW;
        else if (i_clr) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (i_enable && !fault_active && i_temp_feedback == 0) state_next = AMBIENT;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    next_heater_full = 1'b0;
    next_heater_medium = 1'b0;
    next_heater_low = 1'b0;
    next_aircon_full = 1'b0;
    next_aircon_medium = 1'b0;
    next_aircon_low = 1'b0;
    next_fan_req = 1'b0;
    next_state_code = 3;
    unique case (state_r)
      HEAT_LOW: begin
        next_heater_low = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 0;
      end
      HEAT_MED: begin
        next_heater_medium = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 1;
      end
      HEAT_FULL: begin
        next_heater_full = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 2;
      end
      AMBIENT: begin
        next_fan_req = 1'b0;
        next_state_code = 3;
      end
      COOL_LOW: begin
        next_aircon_low = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 4;
      end
      COOL_MED: begin
        next_aircon_medium = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 5;
      end
      COOL_FULL: begin
        next_aircon_full = 1'b1;
        next_fan_req = 1'b1;
        next_state_code = 6;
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
  _auto_tr_HEAT_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_FULL);
  _auto_tr_HEAT_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_MED);
  _auto_tr_HEAT_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_LOW);
  _auto_tr_HEAT_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_FULL);
  _auto_tr_HEAT_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_MED);
  _auto_tr_HEAT_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_LOW);
  _auto_tr_HEAT_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_FULL);
  _auto_tr_HEAT_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_MED);
  _auto_tr_HEAT_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_LOW);
  _auto_tr_HEAT_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_FULL);
  _auto_tr_HEAT_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_MED);
  _auto_tr_HEAT_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_LOW);
  _auto_tr_HEAT_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_FULL);
  _auto_tr_HEAT_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_MED);
  _auto_tr_HEAT_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_LOW);
  _auto_tr_HEAT_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_FULL);
  _auto_tr_HEAT_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_MED);
  _auto_tr_HEAT_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_LOW);
  _auto_tr_HEAT_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_FULL);
  _auto_tr_AMBIENT_to_HEAT_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_MED);
  _auto_tr_AMBIENT_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_LOW);
  _auto_tr_AMBIENT_to_COOL_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_FULL);
  _auto_tr_AMBIENT_to_COOL_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_MED);
  _auto_tr_AMBIENT_to_COOL_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_LOW);
  _auto_tr_AMBIENT_to_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_FULL);
  _auto_tr_COOL_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_MED);
  _auto_tr_COOL_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_LOW);
  _auto_tr_COOL_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_FULL);
  _auto_tr_COOL_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_MED);
  _auto_tr_COOL_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_LOW);
  _auto_tr_COOL_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_FULL);
  _auto_tr_COOL_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_MED);
  _auto_tr_COOL_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_LOW);
  _auto_tr_COOL_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_FULL);
  _auto_tr_COOL_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_MED);
  _auto_tr_COOL_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_LOW);
  _auto_tr_COOL_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_FULL);
  _auto_tr_COOL_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_MED);
  _auto_tr_COOL_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_LOW);
  _auto_tr_COOL_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_FULL);
  _auto_tr_COOL_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_MED);
  _auto_tr_COOL_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_LOW);
  _auto_tr_COOL_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  // synopsys translate_on

endmodule

