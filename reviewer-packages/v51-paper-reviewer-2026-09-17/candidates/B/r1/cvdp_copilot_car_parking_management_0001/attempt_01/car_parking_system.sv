// Car Parking Management System
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off IMPLICITSTATIC */
/* verilator lint_off UNUSEDPARAM */
module car_parking_system #(
    parameter int TOTAL_SPACES = 12
)(
    input logic clk,
    input logic reset,
    input logic vehicle_entry_sensor,
    input logic vehicle_exit_sensor,

    output logic [$clog2(TOTAL_SPACES+1)-1:0] available_spaces,
    output logic [$clog2(TOTAL_SPACES+1)-1:0] count_car,
    output logic led_status,

    output logic [6:0] seven_seg_display_available_tens,
    output logic [6:0] seven_seg_display_available_units,
    output logic [6:0] seven_seg_display_count_tens,
    output logic [6:0] seven_seg_display_count_units
);

    // Width for counters
    localparam int WIDTH = $clog2(TOTAL_SPACES+1);
    // Sized local copy of TOTAL_SPACES to avoid width-mismatch warnings
    // Sized local copy of TOTAL_SPACES to avoid width-mismatch warnings
    localparam logic [WIDTH-1:0] TOTAL_SPACES_L = TOTAL_SPACES;

    // FSM states
    typedef enum logic [1:0] {S_IDLE=2'd0, S_ENTRY=2'd1, S_EXIT=2'd2, S_FULL=2'd3} state_t;
    state_t state, next_state;

    // Synchronize and detect rising edges for sensors
    logic entry_sync, entry_sync_d;
    logic exit_sync, exit_sync_d;
    wire entry_rise = entry_sync & ~entry_sync_d;
    wire exit_rise  = exit_sync  & ~exit_sync_d;

    // Sequential synchronization
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            entry_sync <= 1'b0;
            entry_sync_d <= 1'b0;
            exit_sync <= 1'b0;
            exit_sync_d <= 1'b0;
        end else begin
            entry_sync_d <= entry_sync;
            entry_sync <= vehicle_entry_sensor;
            exit_sync_d <= exit_sync;
            exit_sync <= vehicle_exit_sensor;
        end
    end

    // Default next state
    always_comb begin
        next_state = state;
        case (state)
            S_IDLE: begin
                if (entry_rise) begin
                    if (available_spaces == 0)
                        next_state = S_FULL;
                    else
                        next_state = S_ENTRY;
                end else if (exit_rise) begin
                    if (count_car > 0)
                        next_state = S_EXIT;
                    else
                        next_state = S_IDLE;
                end
            end
            S_ENTRY: begin
                // after processing, decide if full
                if ((available_spaces - 1) == 0)
                    next_state = S_FULL;
                else
                    next_state = S_IDLE;
            end
            S_EXIT: begin
                next_state = S_IDLE;
            end
            S_FULL: begin
                if (exit_rise && count_car > 0)
                    next_state = S_EXIT;
                else if (reset)
                    next_state = S_IDLE;
                else
                    next_state = S_FULL;
            end
            default: next_state = S_IDLE;
        endcase
    end

    // Sequential state and counters
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= S_IDLE;
            available_spaces <= TOTAL_SPACES_L;
            count_car <= {WIDTH{1'b0}};
            led_status <= 1'b1;
        end else begin
            state <= next_state;
            case (state)
                S_IDLE: begin
                    // No automatic changes; handled on entering processing states
                    led_status <= (available_spaces != 0);
                end
                S_ENTRY: begin
                    // perform one entry
                    if (available_spaces != 0) begin
                        available_spaces <= available_spaces - 1;
                        count_car <= count_car + 1;
                    end
                    led_status <= ((available_spaces - 1) != 0);
                end
                S_EXIT: begin
                    // perform one exit
                    if (count_car != 0) begin
                        available_spaces <= available_spaces + 1;
                        count_car <= count_car - 1;
                    end
                    led_status <= 1'b1;
                end
                S_FULL: begin
                    // deny entry; led off
                    led_status <= 1'b0;
                end
            endcase
        end
    end

    // 7-seg encoder function: bit6 = A ... bit0 = G
    function automatic logic [6:0] seg7(input int digit);
        begin
            unique case (digit)
                0: seg7 = 7'b1111110; // 0
                1: seg7 = 7'b0110000; // 1
                2: seg7 = 7'b1101101; // 2
                3: seg7 = 7'b1111001; // 3
                4: seg7 = 7'b0110011; // 4
                5: seg7 = 7'b1011011; // 5
                6: seg7 = 7'b1011111; // 6
                7: seg7 = 7'b1110000; // 7
                8: seg7 = 7'b1111111; // 8
                9: seg7 = 7'b1111011; // 9
                default: seg7 = 7'b0000000; // blank for out-of-range
            endcase
        end
    endfunction

    // Combinational display assignments - compute digits directly
    assign seven_seg_display_available_tens  = seg7(int'($unsigned(available_spaces)) / 10);
    assign seven_seg_display_available_units = seg7(int'($unsigned(available_spaces)) % 10);
    assign seven_seg_display_count_tens      = seg7(int'($unsigned(count_car)) / 10);
    assign seven_seg_display_count_units     = seg7(int'($unsigned(count_car)) % 10);

endmodule
