//! ---
//! spec_md: doc/specs/thermostat.md
//! tags: [thermostat, fsm, heating, cooling, fan]
//! ---
//!
//! Thermostat controller FSM: switches between heating and cooling based on
//! 6-bit temperature feedback, supports fault latching, enable/disable, and
//! fan override. Outputs are registered (1-cycle) and reset asynchronously low.
/// Seven-state thermostat FSM (HEAT_LOW, HEAT_MED, HEAT_FULL, AMBIENT,
/// COOL_LOW, COOL_MED, COOL_FULL). Overrides: async active-low reset,
/// fault latching, and enable/disable. Outputs are 1-cycle pipe_reg registered.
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
  
  logic i_full_cold;
  assign i_full_cold = i_temp_feedback[5];
  logic i_medium_cold;
  assign i_medium_cold = i_temp_feedback[4];
  logic i_low_cold;
  assign i_low_cold = i_temp_feedback[3];
  logic i_low_hot;
  assign i_low_hot = i_temp_feedback[2];
  logic i_medium_hot;
  assign i_medium_hot = i_temp_feedback[1];
  logic i_full_hot;
  assign i_full_hot = i_temp_feedback[0];
  
  logic next_h_full;
  logic next_h_med;
  logic next_h_low;
  logic next_c_full;
  logic next_c_med;
  logic next_c_low;
  logic [2:0] state_code;
  logic override_off;
  
  always_ff @(posedge i_clk or negedge i_rst) begin
    if ((!i_rst)) begin
      state_r <= AMBIENT;
      fault_latched <= 1'b0;
      o_heater_full <= 0;
      o_heater_medium <= 0;
      o_heater_low <= 0;
      o_aircon_full <= 0;
      o_aircon_medium <= 0;
      o_aircon_low <= 0;
      o_fan <= 0;
      o_state <= 3'd3;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        HEAT_LOW: begin
          // Inputs
          // [5]=full_cold ... [0]=full_hot
          // Registered outputs (1-cycle latency) with async active-low reset
          // Current FSM state observable as a 3-bit registered output
          // AMBIENT on reset
          // Internal latched fault: once set by i_fault, stays set until i_clr
          // Intermediate wires driven in comb (per-state overrides)
          // Convenience bit extracts
          // Defaults: clear outputs and state code -> AMBIENT; compute overrides
          // AMBIENT
          // State: HEAT_LOW
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        HEAT_MED: begin
          // State: HEAT_MED
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        HEAT_FULL: begin
          // State: HEAT_FULL
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        AMBIENT: begin
          // State: AMBIENT
          // all outputs remain off
          // remain ambient when disabled
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        COOL_LOW: begin
          // State: COOL_LOW
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        COOL_MED: begin
          // State: COOL_MED
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
        end
        COOL_FULL: begin
          // State: COOL_FULL
          if (i_fault) begin
            fault_latched <= 1'b1;
          end else if (i_clr) begin
            fault_latched <= 1'b0;
          end
          o_heater_full <= override_off ? 1'b0 : next_h_full;
          o_heater_medium <= override_off ? 1'b0 : next_h_med;
          o_heater_low <= override_off ? 1'b0 : next_h_low;
          o_aircon_full <= override_off ? 1'b0 : next_c_full;
          o_aircon_medium <= override_off ? 1'b0 : next_c_med;
          o_aircon_low <= override_off ? 1'b0 : next_c_low;
          o_fan <= override_off ? 1'b0 : next_h_full || next_h_med || next_h_low || next_c_full || next_c_med || next_c_low || i_fan_on;
          o_state <= state_code;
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
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      HEAT_MED: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      HEAT_FULL: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      AMBIENT: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      COOL_LOW: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      COOL_MED: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      COOL_FULL: begin
        if (!i_enable) state_next = AMBIENT;
        else if (i_clr && !i_fault) state_next = AMBIENT;
        else if (i_full_cold) state_next = HEAT_FULL;
        else if (i_medium_cold) state_next = HEAT_MED;
        else if (i_low_cold) state_next = HEAT_LOW;
        else if (i_full_hot) state_next = COOL_FULL;
        else if (i_medium_hot) state_next = COOL_MED;
        else if (i_low_hot) state_next = COOL_LOW;
        else if (!(i_full_cold || i_medium_cold || i_low_cold || i_full_hot || i_medium_hot || i_low_hot)) state_next = AMBIENT;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    next_h_full = 1'b0;
    next_h_med = 1'b0;
    next_h_low = 1'b0;
    next_c_full = 1'b0;
    next_c_med = 1'b0;
    next_c_low = 1'b0;
    state_code = 3'd3;
    override_off = i_fault || fault_latched || !i_enable;
    unique case (state_r)
      HEAT_LOW: begin
        next_h_low = 1'b1;
        state_code = 3'd0;
      end
      HEAT_MED: begin
        next_h_med = 1'b1;
        state_code = 3'd1;
      end
      HEAT_FULL: begin
        next_h_full = 1'b1;
        state_code = 3'd2;
      end
      AMBIENT: begin
        state_code = 3'd3;
      end
      COOL_LOW: begin
        next_c_low = 1'b1;
        state_code = 3'd4;
      end
      COOL_MED: begin
        next_c_med = 1'b1;
        state_code = 3'd5;
      end
      COOL_FULL: begin
        next_c_full = 1'b1;
        state_code = 3'd6;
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

