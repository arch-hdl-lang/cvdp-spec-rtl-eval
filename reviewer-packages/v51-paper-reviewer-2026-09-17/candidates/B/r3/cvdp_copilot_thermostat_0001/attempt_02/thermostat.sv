// thermostat.sv
module thermostat(
    input  logic [5:0] i_temp_feedback,
    input  logic       i_fan_on,
    input  logic       i_enable,
    input  logic       i_fault,
    input  logic       i_clr,
    input  logic       i_clk,
    input  logic       i_rst, // asynchronous active-low

    output logic       o_heater_full,
    output logic       o_heater_medium,
    output logic       o_heater_low,
    output logic       o_aircon_full,
    output logic       o_aircon_medium,
    output logic       o_aircon_low,
    output logic       o_fan,
    output logic [2:0] o_state
);

// State encoding
localparam logic [2:0]
    HEAT_LOW  = 3'b000,
    HEAT_MED  = 3'b001,
    HEAT_FULL = 3'b010,
    AMBIENT   = 3'b011,
    COOL_LOW  = 3'b100,
    COOL_MED  = 3'b101,
    COOL_FULL = 3'b110;

logic [2:0] state_reg;
logic       fault_reg;

// Sequential: state and fault latching
always_ff @(posedge i_clk or negedge i_rst) begin
    if (!i_rst) begin
        state_reg <= AMBIENT;
        fault_reg <= 1'b0;
    end else begin
        // latch/clear fault (persistent until i_clr)
        if (i_fault)
            fault_reg <= 1'b1;
        else if (i_clr)
            fault_reg <= 1'b0;

        // State transitions: only when not in fault and enabled
        if (i_fault || fault_reg) begin
            // while fault present, remain forced off; if clearing, go to AMBIENT
            if (i_clr)
                state_reg <= AMBIENT;
            else
                state_reg <= state_reg;
        end else if (!i_enable) begin
            // disabled: move to AMBIENT internally
            state_reg <= AMBIENT;
        end else begin
            // Temperature priority: cold first (full -> med -> low), then hot (full -> med -> low)
            if (i_temp_feedback[5]) // full cold
                state_reg <= HEAT_FULL;
            else if (i_temp_feedback[4]) // medium cold
                state_reg <= HEAT_MED;
            else if (i_temp_feedback[3]) // low cold
                state_reg <= HEAT_LOW;
            else if (i_temp_feedback[0]) // full hot
                state_reg <= COOL_FULL;
            else if (i_temp_feedback[1]) // medium hot
                state_reg <= COOL_MED;
            else if (i_temp_feedback[2]) // low hot
                state_reg <= COOL_LOW;
            else
                state_reg <= AMBIENT;
        end
    end
end

// Outputs: synchronous to clock, asynchronous reset
always_ff @(posedge i_clk or negedge i_rst) begin
    if (!i_rst) begin
        o_heater_full   <= 1'b0;
        o_heater_medium <= 1'b0;
        o_heater_low    <= 1'b0;
        o_aircon_full   <= 1'b0;
        o_aircon_medium <= 1'b0;
        o_aircon_low    <= 1'b0;
        o_fan           <= 1'b0;
        o_state         <= AMBIENT;
    end else begin
        o_state <= state_reg;

        // Highest priority overrides: fault -> disable -> normal
        if (i_fault || fault_reg) begin
            // all outputs forced off
            o_heater_full   <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low    <= 1'b0;
            o_aircon_full   <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low    <= 1'b0;
            o_fan           <= 1'b0;
        end else if (!i_enable) begin
            // disabled: outputs off
            o_heater_full   <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low    <= 1'b0;
            o_aircon_full   <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low    <= 1'b0;
            o_fan           <= 1'b0;
        end else begin
            // Normal operation: set outputs based on state
            case (state_reg)
                HEAT_FULL: begin
                    o_heater_full   <= 1'b1;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b0;
                end
                HEAT_MED: begin
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b1;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b0;
                end
                HEAT_LOW: begin
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b1;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b0;
                end
                COOL_FULL: begin
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b1;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b0;
                end
                COOL_MED: begin
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b1;
                    o_aircon_low    <= 1'b0;
                end
                COOL_LOW: begin
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b1;
                end
                default: begin // AMBIENT and any other
                    o_heater_full   <= 1'b0;
                    o_heater_medium <= 1'b0;
                    o_heater_low    <= 1'b0;
                    o_aircon_full   <= 1'b0;
                    o_aircon_medium <= 1'b0;
                    o_aircon_low    <= 1'b0;
                end
            endcase

            // Fan is on if any heating/cooling state is active OR user forced on
            if ((state_reg == HEAT_FULL) || (state_reg == HEAT_MED) || (state_reg == HEAT_LOW) ||
                (state_reg == COOL_FULL) || (state_reg == COOL_MED) || (state_reg == COOL_LOW) ||
                i_fan_on)
                o_fan <= 1'b1;
            else
                o_fan <= 1'b0;
        end
    end
end

endmodule
