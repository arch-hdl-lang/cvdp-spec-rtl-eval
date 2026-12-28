// Thermostat controller per spec
module thermostat(
    input  logic [5:0] i_temp_feedback,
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
localparam logic [2:0]
    HEAT_LOW   = 3'b000,
    HEAT_MED   = 3'b001,
    HEAT_FULL  = 3'b010,
    AMBIENT    = 3'b011,
    COOL_LOW   = 3'b100,
    COOL_MED   = 3'b101,
    COOL_FULL  = 3'b110;

// Internal state register and fault latch
logic [2:0] state_reg, next_state;
logic fault_latched;

// Temp input naming for clarity
wire i_full_cold   = i_temp_feedback[5];
wire i_medium_cold = i_temp_feedback[4];
wire i_low_cold    = i_temp_feedback[3];
wire i_low_hot     = i_temp_feedback[2];
wire i_medium_hot  = i_temp_feedback[1];
wire i_full_hot    = i_temp_feedback[0];

// Next-state combinational logic (evaluated from inputs)
always_comb begin
    // Default stays in AMBIENT
    next_state = AMBIENT;

    // Cold conditions highest priority
    if (i_full_cold) begin
        next_state = HEAT_FULL;
    end else if (i_medium_cold) begin
        next_state = HEAT_MED;
    end else if (i_low_cold) begin
        next_state = HEAT_LOW;
    end else begin
        // Hot conditions
        if (i_full_hot) begin
            next_state = COOL_FULL;
        end else if (i_medium_hot) begin
            next_state = COOL_MED;
        end else if (i_low_hot) begin
            next_state = COOL_LOW;
        end else begin
            next_state = AMBIENT;
        end
    end
end

// Sequential: state and fault latch. Asynchronous active-low reset.
always_ff @(posedge i_clk or negedge i_rst) begin
    if (!i_rst) begin
        state_reg     <= AMBIENT;
        fault_latched <= 1'b0;
    end else begin
        // Fault latching and clearing
        if (i_clr) begin
            fault_latched <= 1'b0; // clear fault
            state_reg <= AMBIENT;  // return to AMBIENT on next clock per spec
        end else begin
            if (i_fault)
                fault_latched <= 1'b1;

            // Enable handling: when disabled, move to AMBIENT
            if (!i_enable) begin
                state_reg <= AMBIENT;
            end else begin
                // Normal operation: update state from inputs
                state_reg <= next_state;
            end
        end
    end
end

// Combinational outputs derived from state (used to drive registered outputs)
logic heater_full_n, heater_med_n, heater_low_n;
logic aircon_full_n, aircon_med_n, aircon_low_n;

// Combinational logic: derive desired HVAC signals from the current state.
always_comb begin
    heater_full_n  = 1'b0;
    heater_med_n   = 1'b0;
    heater_low_n   = 1'b0;
    aircon_full_n  = 1'b0;
    aircon_med_n   = 1'b0;
    aircon_low_n   = 1'b0;

    case (state_reg)
        HEAT_FULL:  heater_full_n  = 1'b1;
        HEAT_MED:   heater_med_n   = 1'b1;
        HEAT_LOW:   heater_low_n   = 1'b1;
        COOL_FULL:  aircon_full_n  = 1'b1;
        COOL_MED:   aircon_med_n   = 1'b1;
        COOL_LOW:   aircon_low_n   = 1'b1;
        default: ; // AMBIENT: all zeros
    endcase
end

// Output registers updated synchronously with asynchronous reset
logic heater_full_r, heater_med_r, heater_low_r;
logic aircon_full_r, aircon_med_r, aircon_low_r;
logic fan_r;

always_ff @(posedge i_clk or negedge i_rst) begin
    if (!i_rst) begin
        heater_full_r  <= 1'b0;
        heater_med_r   <= 1'b0;
        heater_low_r   <= 1'b0;
        aircon_full_r  <= 1'b0;
        aircon_med_r   <= 1'b0;
        aircon_low_r   <= 1'b0;
        fan_r          <= 1'b0;
    end else begin
        // Default all off
        heater_full_r  <= 1'b0;
        heater_med_r   <= 1'b0;
        heater_low_r   <= 1'b0;
        aircon_full_r  <= 1'b0;
        aircon_med_r   <= 1'b0;
        aircon_low_r   <= 1'b0;
        fan_r          <= 1'b0;

        // combinational outputs are driven by separate always_comb block

        // Apply overrides: fault or disabled forces outputs low
        if (!fault_latched && !i_fault && i_enable) begin
            heater_full_r  <= heater_full_n;
            heater_med_r   <= heater_med_n;
            heater_low_r   <= heater_low_n;
            aircon_full_r  <= aircon_full_n;
            aircon_med_r   <= aircon_med_n;
            aircon_low_r   <= aircon_low_n;

            // Fan: on if any HVAC output active OR user requested
            if (heater_full_n || heater_med_n || heater_low_n ||
                aircon_full_n || aircon_med_n || aircon_low_n ||
                i_fan_on) begin
                fan_r <= 1'b1;
            end else begin
                fan_r <= 1'b0;
            end
        end else begin
            // When fault latched or i_fault asserted or disabled, outputs remain 0
            heater_full_r  <= 1'b0;
            heater_med_r   <= 1'b0;
            heater_low_r   <= 1'b0;
            aircon_full_r  <= 1'b0;
            aircon_med_r   <= 1'b0;
            aircon_low_r   <= 1'b0;
            fan_r          <= 1'b0;
        end
    end
end

// Drive outputs
assign o_heater_full   = heater_full_r;
assign o_heater_medium = heater_med_r;
assign o_heater_low    = heater_low_r;
assign o_aircon_full   = aircon_full_r;
assign o_aircon_medium = aircon_med_r;
assign o_aircon_low    = aircon_low_r;
assign o_fan           = fan_r;
assign o_state         = state_reg;

endmodule
