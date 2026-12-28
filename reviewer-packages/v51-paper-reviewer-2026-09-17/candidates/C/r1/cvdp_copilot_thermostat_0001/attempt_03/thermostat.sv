/// Thermostat controller FSM: switches between heating and cooling based on
/// temperature feedback. Respects async active-low reset, enable, and a
/// latched fault that is cleared by i_clr. Outputs are registered (synchronous
/// to i_clk) and asynchronously reset.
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
  
  logic nh_full_h;
  logic nh_med_h;
  logic nh_low_h;
  logic nc_full_c;
  logic nc_med_c;
  logic nc_low_c;
  logic nf;
  logic [2:0] state_code;
  logic [2:0] ns_code;
  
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
      // [5]=full_cold .. [0]=full_hot
      // AMBIENT on reset
      // internal latched fault: once set by i_fault, remains until i_clr (or reset)
      // internal wires for next-output computation
      // next-state code: encode the state the FSM will take on the next clock
      // (used so the registered o_state reflects the new state after the edge)
      // Default assignments: compute next-output values from current state and
      // overriding conditions (fault or disabled).  These comb results are
      // written into the registered outputs in the seq block below.
      // default next-output values (all zero)
      // heater full
      // aircon full
      // fan
      // compute the *next* state encoding using the same prioritized guards
      // as the FSM transitions so that o_state (a registered output) will
      // reflect the new state on the following clock edge.  We compute
      // ns_code first and then derive the next-cycle outputs from ns_code
      // so that o_state and the registered heater/aircon/fan outputs are
      // consistent after the clock edge.
      // default AMBIENT
      // HEAT_FULL
      // HEAT_MED
      // HEAT_LOW
      // COOL_FULL
      // COOL_MED
      // COOL_LOW
      // map next-state (ns_code) -> next-cycle active outputs
      // HEAT_LOW
      // HEAT_MED
      // HEAT_FULL// AMBIENT: no heaters/aircon
      // COOL_LOW
      // COOL_MED
      // COOL_FULL
      // fan is on if any heater/aircon output active OR user-requested fan
      // Overrides: fault or disabled force all outputs (including fan) to 0
      // encode present state for internal/debug use
      // update registered outputs and the fault latch on clock edge
      // latch/clear fault
      if (i_fault) begin
        fault_latched <= 1'b1;
      end else if (i_clr) begin
        fault_latched <= 1'b0;
      end
      // write registered outputs (1-cycle pipe_reg latency)
      o_heater_full <= nh_full_h;
      o_heater_medium <= nh_med_h;
      o_heater_low <= nh_low_h;
      o_aircon_full <= nc_full_c;
      o_aircon_medium <= nc_med_c;
      o_aircon_low <= nc_low_c;
      o_fan <= nf;
      o_state <= ns_code;
      unique case (state_r)
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      HEAT_LOW: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      HEAT_MED: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      HEAT_FULL: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      AMBIENT: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      COOL_LOW: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      COOL_MED: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      COOL_FULL: begin
        if (i_clr) state_next = AMBIENT;
        else if (!i_enable && !i_clr) state_next = AMBIENT;
        else if (!fault_latched && i_enable && i_temp_feedback[5]) state_next = HEAT_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[4]) state_next = HEAT_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[3]) state_next = HEAT_LOW;
        else if (!fault_latched && i_enable && i_temp_feedback[0]) state_next = COOL_FULL;
        else if (!fault_latched && i_enable && i_temp_feedback[1]) state_next = COOL_MED;
        else if (!fault_latched && i_enable && i_temp_feedback[2]) state_next = COOL_LOW;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    nh_full_h = 1'b0;
    nh_med_h = 1'b0;
    nh_low_h = 1'b0;
    nc_full_c = 1'b0;
    nc_med_c = 1'b0;
    nc_low_c = 1'b0;
    nf = 1'b0;
    ns_code = 3'd3;
    case (state_r)
      HEAT_LOW: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      HEAT_MED: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      HEAT_FULL: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      AMBIENT: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      COOL_LOW: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      COOL_MED: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
      COOL_FULL: begin
        if (i_clr) begin
          ns_code = 3'd3;
        end else if (!i_enable && !i_clr) begin
          ns_code = 3'd3;
        end else if (!fault_latched && i_enable && i_temp_feedback[5]) begin
          ns_code = 3'd2;
        end else if (!fault_latched && i_enable && i_temp_feedback[4]) begin
          ns_code = 3'd1;
        end else if (!fault_latched && i_enable && i_temp_feedback[3]) begin
          ns_code = 3'd0;
        end else if (!fault_latched && i_enable && i_temp_feedback[0]) begin
          ns_code = 3'd6;
        end else if (!fault_latched && i_enable && i_temp_feedback[1]) begin
          ns_code = 3'd5;
        end else if (!fault_latched && i_enable && i_temp_feedback[2]) begin
          ns_code = 3'd4;
        end
      end
    endcase
    state_code = 3'd0;
    case (ns_code)
      3'd0: begin
        nh_low_h = 1'b1;
      end
      3'd1: begin
        nh_med_h = 1'b1;
      end
      3'd2: begin
        nh_full_h = 1'b1;
      end
      3'd4: begin
        nc_low_c = 1'b1;
      end
      3'd5: begin
        nc_med_c = 1'b1;
      end
      3'd6: begin
        nc_full_c = 1'b1;
      end
    endcase
    nf = i_fan_on || nh_full_h || nh_med_h || nh_low_h || nc_full_c || nc_med_c || nc_low_c;
    if (fault_latched || !i_enable) begin
      nh_full_h = 1'b0;
      nh_med_h = 1'b0;
      nh_low_h = 1'b0;
      nc_full_c = 1'b0;
      nc_med_c = 1'b0;
      nc_low_c = 1'b0;
      nf = 1'b0;
    end
    state_code = 3'd0;
    case (state_r)
      HEAT_LOW: begin
        state_code = 3'd0;
      end
      HEAT_MED: begin
        state_code = 3'd1;
      end
      HEAT_FULL: begin
        state_code = 3'd2;
      end
      AMBIENT: begin
        state_code = 3'd3;
      end
      COOL_LOW: begin
        state_code = 3'd4;
      end
      COOL_MED: begin
        state_code = 3'd5;
      end
      COOL_FULL: begin
        state_code = 3'd6;
      end
    endcase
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
  _auto_tr_HEAT_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == AMBIENT);
  _auto_tr_HEAT_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_FULL);
  _auto_tr_HEAT_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_MED);
  _auto_tr_HEAT_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == HEAT_LOW);
  _auto_tr_HEAT_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_FULL);
  _auto_tr_HEAT_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_MED);
  _auto_tr_HEAT_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_MED && state_next == COOL_LOW);
  _auto_tr_HEAT_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == AMBIENT);
  _auto_tr_HEAT_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_FULL);
  _auto_tr_HEAT_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_MED);
  _auto_tr_HEAT_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == HEAT_LOW);
  _auto_tr_HEAT_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_FULL);
  _auto_tr_HEAT_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_MED);
  _auto_tr_HEAT_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == HEAT_FULL && state_next == COOL_LOW);
  _auto_tr_AMBIENT_to_AMBIENT: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == AMBIENT);
  _auto_tr_AMBIENT_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_FULL);
  _auto_tr_AMBIENT_to_HEAT_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_MED);
  _auto_tr_AMBIENT_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == HEAT_LOW);
  _auto_tr_AMBIENT_to_COOL_FULL: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_FULL);
  _auto_tr_AMBIENT_to_COOL_MED: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_MED);
  _auto_tr_AMBIENT_to_COOL_LOW: cover property (@(posedge i_clk) state_r == AMBIENT && state_next == COOL_LOW);
  _auto_tr_COOL_LOW_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == AMBIENT);
  _auto_tr_COOL_LOW_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_FULL);
  _auto_tr_COOL_LOW_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_MED);
  _auto_tr_COOL_LOW_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == HEAT_LOW);
  _auto_tr_COOL_LOW_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_FULL);
  _auto_tr_COOL_LOW_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_MED);
  _auto_tr_COOL_LOW_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_LOW && state_next == COOL_LOW);
  _auto_tr_COOL_MED_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == AMBIENT);
  _auto_tr_COOL_MED_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_FULL);
  _auto_tr_COOL_MED_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_MED);
  _auto_tr_COOL_MED_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == HEAT_LOW);
  _auto_tr_COOL_MED_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_FULL);
  _auto_tr_COOL_MED_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_MED);
  _auto_tr_COOL_MED_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_MED && state_next == COOL_LOW);
  _auto_tr_COOL_FULL_to_AMBIENT: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_AMBIENT_1: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == AMBIENT);
  _auto_tr_COOL_FULL_to_HEAT_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_FULL);
  _auto_tr_COOL_FULL_to_HEAT_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_MED);
  _auto_tr_COOL_FULL_to_HEAT_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == HEAT_LOW);
  _auto_tr_COOL_FULL_to_COOL_FULL: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_FULL);
  _auto_tr_COOL_FULL_to_COOL_MED: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_MED);
  _auto_tr_COOL_FULL_to_COOL_LOW: cover property (@(posedge i_clk) state_r == COOL_FULL && state_next == COOL_LOW);
  // synopsys translate_on

endmodule

// State transitions: prioritized via mutually-exclusive guards. i_clr
// forces AMBIENT on the next clock; while fault_latched is set the FSM holds
// (no temperature-driven transitions).
// idempotent
