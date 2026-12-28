// thermostat.sv
// Thermostat controller per specification
module thermostat (
    input  logic [5:0] i_temp_feedback, // [5]=full_cold, [4]=medium_cold, [3]=low_cold, [2]=low_hot, [1]=medium_hot, [0]=full_hot
    input  logic       i_fan_on,
    input  logic       i_enable,
    input  logic       i_fault,
    input  logic       i_clr,
    input  logic       i_clk,
    input  logic       i_rst, // asynchronous active-low reset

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
    localparam logic [2:0] HEAT_LOW  = 3'b000;
    localparam logic [2:0] HEAT_MED  = 3'b001;
    localparam logic [2:0] HEAT_FULL = 3'b010;
    localparam logic [2:0] AMBIENT   = 3'b011;
    localparam logic [2:0] COOL_LOW  = 3'b100;
    localparam logic [2:0] COOL_MED  = 3'b101;
    localparam logic [2:0] COOL_FULL = 3'b110;

    // Internal state and outputs
    logic [2:0] state_r, state_n;
    logic       heater_full_n, heater_med_n, heater_low_n;
    logic       aircon_full_n, aircon_med_n, aircon_low_n;
    logic       fan_n;
    logic [2:0] temp_state;

    // Fault latch: once i_fault asserted, latch until i_clr
    logic fault_latched_r;

    // Extract feedback bits for readability
    wire full_cold   = i_temp_feedback[5];
    wire medium_cold = i_temp_feedback[4];
    wire low_cold    = i_temp_feedback[3];
    wire low_hot     = i_temp_feedback[2];
    wire medium_hot  = i_temp_feedback[1];
    wire full_hot    = i_temp_feedback[0];

    // Combinational next-state based on priority, respecting enable and fault latch
    always_comb begin
        // Default next state: hold
        state_n = state_r;
        // Temperature-driven candidate
        if (full_cold) temp_state = HEAT_FULL;
        else if (medium_cold) temp_state = HEAT_MED;
        else if (low_cold) temp_state = HEAT_LOW;
        else if (full_hot) temp_state = COOL_FULL;
        else if (medium_hot) temp_state = COOL_MED;
        else if (low_hot) temp_state = COOL_LOW;
        else temp_state = AMBIENT;

        if (!i_enable) begin
            // Disabled: move to AMBIENT
            state_n = AMBIENT;
        end else begin
            // Enabled
            if (fault_latched_r) begin
                if (i_clr) begin
                    // Clearing fault: go to AMBIENT
                    state_n = AMBIENT;
                end else begin
                    // While fault latched, hold current state
                    state_n = state_r;
                end
            end else begin
                // Normal operation: follow temperature
                state_n = temp_state;
            end
        end
    end

    // Combinational outputs derived from state_n (state after clock)
    always_comb begin
        heater_full_n  = 1'b0;
        heater_med_n   = 1'b0;
        heater_low_n   = 1'b0;
        aircon_full_n  = 1'b0;
        aircon_med_n   = 1'b0;
        aircon_low_n   = 1'b0;
        fan_n          = 1'b0;

        case (state_n)
            HEAT_FULL: begin heater_full_n = 1'b1; end
            HEAT_MED:  begin heater_med_n  = 1'b1; end
            HEAT_LOW:  begin heater_low_n  = 1'b1; end
            COOL_FULL: begin aircon_full_n = 1'b1; end
            COOL_MED:  begin aircon_med_n  = 1'b1; end
            COOL_LOW:  begin aircon_low_n  = 1'b1; end
            default: begin end
        endcase

        // Fan is on if any heater/aircon active OR user requested fan
        if (heater_full_n || heater_med_n || heater_low_n || aircon_full_n || aircon_med_n || aircon_low_n || i_fan_on)
            fan_n = 1'b1;
    end

    // Sequential: state, fault latch, and outputs with asynchronous active-low reset
    always @(posedge i_clk or negedge i_rst) begin
        if (!i_rst) begin
            state_r         <= AMBIENT;
            fault_latched_r <= 1'b0;

            o_heater_full   <= 1'b0;
            o_heater_medium <= 1'b0;
            o_heater_low    <= 1'b0;
            o_aircon_full   <= 1'b0;
            o_aircon_medium <= 1'b0;
            o_aircon_low    <= 1'b0;
            o_fan           <= 1'b0;
        end else begin
            // Fault latch update: set when i_fault asserted, cleared when i_clr asserted
            if (i_fault)
                fault_latched_r <= 1'b1;
            else if (i_clr)
                fault_latched_r <= 1'b0;

            // Update state
            state_r <= state_n;

            // Outputs: forced zero if fault latched or i_fault asserted, or disabled
            if (!i_enable || i_fault || fault_latched_r) begin
                o_heater_full   <= 1'b0;
                o_heater_medium <= 1'b0;
                o_heater_low    <= 1'b0;
                o_aircon_full   <= 1'b0;
                o_aircon_medium <= 1'b0;
                o_aircon_low    <= 1'b0;
                o_fan           <= 1'b0;
            end else begin
                o_heater_full   <= heater_full_n;
                o_heater_medium <= heater_med_n;
                o_heater_low    <= heater_low_n;
                o_aircon_full   <= aircon_full_n;
                o_aircon_medium <= aircon_med_n;
                o_aircon_low    <= aircon_low_n;
                o_fan           <= fan_n;
            end
        end
    end

    // Expose state
    assign o_state = state_r;

endmodule
