/// Thermostat controller: FSM-based heating/cooling with overrides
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
  
  logic sel_heater_full;
  logic sel_heater_medium;
  logic sel_heater_low;
  logic sel_aircon_full;
  logic sel_aircon_medium;
  logic sel_aircon_low;
  logic sel_fan;
  logic override_off;
  
  always_ff @(posedge i_clk or negedge i_rst) begin
    if ((!i_rst)) begin
      state_r <= AMBIENT;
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
      // Ports
      // 3-bit state output (reflects FSM state); AMBIENT = 3'b011 on reset
      // Internal combinational selects (driven in comb blocks)
      // Temp feedback decoded (combinational views)
      // Declare FSM states and reset state
      // Default assignments (applied before each state's body)
      // default: no outputs
      // override when disabled or faulted: forces all outputs off
      // fan default — will be updated per-state; include i_fan_on only when not overridden
      // Registered port updates: apply the combinational selects into pipe_regs
      // drive outputs according to selects (registered, visible 1 cycle later)
      o_heater_full <= sel_heater_full;
      o_heater_medium <= sel_heater_medium;
      o_heater_low <= sel_heater_low;
      o_aircon_full <= sel_aircon_full;
      o_aircon_medium <= sel_aircon_medium;
      o_aircon_low <= sel_aircon_low;
      // fan follows any active heat/cool OR user request, unless overridden
      o_fan <= sel_fan;
      // reflect current state encoding on o_state
      case (state_r)
        HEAT_LOW: begin
          o_state <= 3'd0;
        end
        HEAT_MED: begin
          o_state <= 3'd1;
        end
        HEAT_FULL: begin
          o_state <= 3'd2;
        end
        AMBIENT: begin
          o_state <= 3'd3;
        end
        COOL_LOW: begin
          o_state <= 3'd4;
        end
        COOL_MED: begin
          o_state <= 3'd5;
        end
        COOL_FULL: begin
          o_state <= 3'd6;
        end
      endcase
      unique case (state_r)
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      HEAT_LOW: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      HEAT_MED: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      HEAT_FULL: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      AMBIENT: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      COOL_LOW: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      COOL_MED: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      COOL_FULL: begin
        if (full_cold) state_next = HEAT_FULL;
        else if (medium_cold) state_next = HEAT_MED;
        else if (low_cold) state_next = HEAT_LOW;
        else if (full_hot) state_next = COOL_FULL;
        else if (medium_hot) state_next = COOL_MED;
        else if (low_hot) state_next = COOL_LOW;
        else if (!(full_cold || medium_cold || low_cold || full_hot || medium_hot || low_hot) || i_clr) state_next = AMBIENT;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    sel_heater_full = 1'b0;
    sel_heater_medium = 1'b0;
    sel_heater_low = 1'b0;
    sel_aircon_full = 1'b0;
    sel_aircon_medium = 1'b0;
    sel_aircon_low = 1'b0;
    override_off = !i_enable || i_fault;
    sel_fan = 1'b0;
    unique case (state_r)
      HEAT_LOW: begin
        // State: HEAT_LOW
        // Only enable outputs when not overridden by fault/disable
        sel_heater_low = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_heater_low);
      end
      HEAT_MED: begin
        // Transitions evaluate temperature feedback each clock
        // State: HEAT_MED
        sel_heater_medium = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_heater_medium);
      end
      HEAT_FULL: begin
        // State: HEAT_FULL
        sel_heater_full = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_heater_full);
      end
      AMBIENT: begin
        // State: AMBIENT
        // no heating/cooling
        sel_fan = !override_off && i_fan_on;
      end
      COOL_LOW: begin
        // State: COOL_LOW
        sel_aircon_low = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_aircon_low);
      end
      COOL_MED: begin
        // State: COOL_MED
        sel_aircon_medium = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_aircon_medium);
      end
      COOL_FULL: begin
        // State: COOL_FULL
        sel_aircon_full = !override_off;
        sel_fan = !override_off && (i_fan_on || sel_aircon_full);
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
  _auto_tr_HEAT_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_FULL);
  _auto_tr_HEAT_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_MED);
  _auto_tr_HEAT_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_LOW);
  _auto_tr_HEAT_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_FULL);
  _auto_tr_HEAT_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_MED);
  _auto_tr_HEAT_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_LOW);
  _auto_tr_HEAT_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_FULL);
  _auto_tr_HEAT_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_MED);
  _auto_tr_HEAT_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_LOW);
  _auto_tr_HEAT_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_FULL);
  _auto_tr_HEAT_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_MED);
  _auto_tr_HEAT_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_LOW);
  _auto_tr_HEAT_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_FULL);
  _auto_tr_AMBIENT_to_HEAT_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_MED);
  _auto_tr_AMBIENT_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_LOW);
  _auto_tr_AMBIENT_to_COOL_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_FULL);
  _auto_tr_AMBIENT_to_COOL_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_MED);
  _auto_tr_AMBIENT_to_COOL_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_LOW);
  _auto_tr_AMBIENT_to_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_FULL);
  _auto_tr_COOL_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_MED);
  _auto_tr_COOL_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_LOW);
  _auto_tr_COOL_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_FULL);
  _auto_tr_COOL_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_MED);
  _auto_tr_COOL_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_LOW);
  _auto_tr_COOL_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_FULL);
  _auto_tr_COOL_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_MED);
  _auto_tr_COOL_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_LOW);
  _auto_tr_COOL_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_FULL);
  _auto_tr_COOL_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_MED);
  _auto_tr_COOL_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_LOW);
  _auto_tr_COOL_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_FULL);
  _auto_tr_COOL_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_MED);
  _auto_tr_COOL_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_LOW);
  _auto_tr_COOL_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_FULL);
  _auto_tr_COOL_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_MED);
  _auto_tr_COOL_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_LOW);
  _auto_tr_COOL_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  // synopsys translate_on

endmodule

