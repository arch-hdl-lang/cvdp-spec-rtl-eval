//! ---
//! spec_md: doc/specs/thermostat.md
//! tags: [thermostat, fsm, control]
//! refs: []
//! ---
//!
//! Seven-state thermostat FSM with asynchronous active-low reset, fault latching,
//! enable override, and registered outputs.
/// Thermostat controller FSM (HEAT_LOW, HEAT_MED, HEAT_FULL, AMBIENT, COOL_LOW, COOL_MED, COOL_FULL).
/// Drives heater/aircon outputs and a fan, with fault and enable overrides.
module thermostat (
  input logic [5:0] i_temp_feedback,
  input logic i_fan_on,
  input logic i_enable,
  input logic i_fault,
  input logic i_clr,
  input logic i_clk,
  input logic i_rst,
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
  
  logic fault_r;
  logic fault_cleared_pulse;
  
  logic full_cold;
  assign full_cold = i_temp_feedback[5];
  logic medium_cold;
  assign medium_cold = i_temp_feedback[4];
  logic low_cold;
  assign low_cold = i_temp_feedback[3];
  logic low_hot;
  assign low_hot = i_temp_feedback[2];
  logic medium_hot;
  assign medium_hot = i_temp_feedback[1];
  logic full_hot;
  assign full_hot = i_temp_feedback[0];
  logic any_temp;
  assign any_temp = full_cold || medium_cold || low_cold || low_hot || medium_hot || full_hot;
  
  always_ff @(posedge i_clk or negedge i_rst) begin
    if ((!i_rst)) begin
      state_r <= AMBIENT;
      fault_r <= 1'b0;
      fault_cleared_pulse <= 1'b0;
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
      unique case (state_r)
        HEAT_LOW: begin
          //! Implements prioritized temperature-driven transitions and override behavior.
          // [5]=full_cold ... [0]=full_hot
          // Latched fault state: once asserted, outputs forced off until cleared by i_clr.
          // One-cycle pulse indicating a fault was cleared (sampled after the edge where i_clr was seen).
          // Combinational helpers: decode feedback bits
          // latch/clear fault
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          // detect that a fault was just cleared (fault_r seen high before this edge and i_clr asserted)
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          // state-driven registered outputs (apply enable/fault overrides)
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b1 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b0 || 1'b1 || 1'b0 || 1'b0 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          // register visible state
          o_state <= 3'd0;
        end
        HEAT_MED: begin
          // priority: fault-clear, disable, cold (full->med->low), hot (full->med->low), ambient
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b1 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b1 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd1;
        end
        HEAT_FULL: begin
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b1 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b1 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd2;
        end
        AMBIENT: begin
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd3;
        end
        COOL_LOW: begin
          // stay AMBIENT if cleared
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b1 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b1 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd4;
        end
        COOL_MED: begin
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b0 && i_enable && !fault_r;
          o_aircon_medium <= 1'b1 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b0 || 1'b0 || 1'b0 || 1'b1 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd5;
        end
        COOL_FULL: begin
          if (i_fault) begin
            fault_r <= 1'b1;
          end else if (i_clr) begin
            fault_r <= 1'b0;
          end
          if (i_clr && fault_r) begin
            fault_cleared_pulse <= 1'b1;
          end else begin
            fault_cleared_pulse <= 1'b0;
          end
          o_heater_full <= 1'b0 && i_enable && !fault_r;
          o_heater_medium <= 1'b0 && i_enable && !fault_r;
          o_heater_low <= 1'b0 && i_enable && !fault_r;
          o_aircon_full <= 1'b1 && i_enable && !fault_r;
          o_aircon_medium <= 1'b0 && i_enable && !fault_r;
          o_aircon_low <= 1'b0 && i_enable && !fault_r;
          o_fan <= (1'b0 || 1'b0 || 1'b0 || 1'b1 || 1'b0 || 1'b0 || i_fan_on) && i_enable && !fault_r;
          o_state <= 3'd6;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      HEAT_LOW: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      HEAT_MED: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      HEAT_FULL: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      AMBIENT: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      COOL_LOW: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      COOL_MED: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
      end
      COOL_FULL: begin
        if (fault_cleared_pulse) state_next = AMBIENT;
        else if (!i_enable) state_next = AMBIENT;
        else if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!any_temp) state_next = AMBIENT;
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
  _auto_tr_HEAT_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_FULL);
  _auto_tr_HEAT_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_MED);
  _auto_tr_HEAT_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == HEAT_LOW);
  _auto_tr_HEAT_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_FULL);
  _auto_tr_HEAT_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_MED);
  _auto_tr_HEAT_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == COOL_LOW);
  _auto_tr_HEAT_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_LOW && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_FULL);
  _auto_tr_HEAT_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_MED);
  _auto_tr_HEAT_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_LOW);
  _auto_tr_HEAT_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_FULL);
  _auto_tr_HEAT_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_MED);
  _auto_tr_HEAT_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_LOW);
  _auto_tr_HEAT_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_FULL);
  _auto_tr_HEAT_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_MED);
  _auto_tr_HEAT_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_LOW);
  _auto_tr_HEAT_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_FULL);
  _auto_tr_HEAT_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_MED);
  _auto_tr_HEAT_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_LOW);
  _auto_tr_HEAT_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_FULL);
  _auto_tr_AMBIENT_to_HEAT_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_MED);
  _auto_tr_AMBIENT_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_LOW);
  _auto_tr_AMBIENT_to_COOL_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_FULL);
  _auto_tr_AMBIENT_to_COOL_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_MED);
  _auto_tr_AMBIENT_to_COOL_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_LOW);
  _auto_tr_AMBIENT_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_FULL);
  _auto_tr_COOL_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_MED);
  _auto_tr_COOL_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_LOW);
  _auto_tr_COOL_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_FULL);
  _auto_tr_COOL_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_MED);
  _auto_tr_COOL_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_LOW);
  _auto_tr_COOL_LOW_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_FULL);
  _auto_tr_COOL_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_MED);
  _auto_tr_COOL_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_LOW);
  _auto_tr_COOL_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_FULL);
  _auto_tr_COOL_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_MED);
  _auto_tr_COOL_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_LOW);
  _auto_tr_COOL_MED_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_FULL);
  _auto_tr_COOL_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_MED);
  _auto_tr_COOL_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_LOW);
  _auto_tr_COOL_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_FULL);
  _auto_tr_COOL_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_MED);
  _auto_tr_COOL_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_LOW);
  _auto_tr_COOL_FULL_to_AMBIENT_2: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  // synopsys translate_on

endmodule

