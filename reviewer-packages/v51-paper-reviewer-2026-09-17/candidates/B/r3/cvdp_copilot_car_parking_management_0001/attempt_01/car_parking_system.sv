module car_parking_system #(
    parameter int TOTAL_SPACES = 12,
    parameter int WIDTH = $clog2(TOTAL_SPACES+1)
)(
    input  logic clk,
    input  logic reset,
    input  logic vehicle_entry_sensor,
    input  logic vehicle_exit_sensor,

    output logic [WIDTH-1:0] available_spaces,
    output logic [WIDTH-1:0] count_car,
    output logic led_status,

    output logic [6:0] seven_seg_display_available_tens,
    output logic [6:0] seven_seg_display_available_units,
    output logic [6:0] seven_seg_display_count_tens,
    output logic [6:0] seven_seg_display_count_units
);

// FSM states
typedef enum logic [1:0] {S_IDLE=2'd0, S_ENTRY=2'd1, S_EXIT=2'd2, S_FULL=2'd3} state_t;
state_t state, next_state;

// previous sensor samples for edge detection
logic prev_entry, prev_exit;
logic entry_edge, exit_edge;

// internal regs
logic [WIDTH-1:0] avail_reg;
logic [WIDTH-1:0] count_reg;

// Combinational next state logic
always_comb begin
    next_state = state;
    if (state == S_IDLE) begin
        if (entry_edge) begin
            if (avail_reg != 0) next_state = S_ENTRY;
            else next_state = S_FULL;
        end else if (exit_edge) begin
            if (count_reg != 0) next_state = S_EXIT;
            else next_state = S_IDLE;
        end
    end else if (state == S_ENTRY) begin
        next_state = S_IDLE;
    end else if (state == S_EXIT) begin
        next_state = S_IDLE;
    end else if (state == S_FULL) begin
        if (exit_edge && count_reg != 0) next_state = S_EXIT;
        else if (avail_reg != 0) next_state = S_IDLE;
    end
end

// Edge detection
assign entry_edge = vehicle_entry_sensor & ~prev_entry;
assign exit_edge  = vehicle_exit_sensor & ~prev_exit;

// Sequential: FSM state, counters, and prev samples
always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
        state <= S_IDLE;
        prev_entry <= 1'b0;
        prev_exit <= 1'b0;
        /* verilator lint_off WIDTHTRUNC */
        // initialize avail_reg safely width-masked
        avail_reg <= (TOTAL_SPACES % (1 << (WIDTH > 0 ? WIDTH : 1)));
        /* verilator lint_on WIDTHTRUNC */
        count_reg <= 0;
    end else begin
        // update FSM state
        state <= next_state;

        // perform actions on state transitions
        case (state)
            S_IDLE: begin
                // nothing here; actions occur in the processing states
            end
            S_ENTRY: begin
                if (avail_reg != 0) begin
                    avail_reg <= avail_reg - 1;
                    count_reg <= count_reg + 1;
                end
            end
            S_EXIT: begin
                if (count_reg != 0) begin
                    avail_reg <= avail_reg + 1;
                    count_reg <= count_reg - 1;
                end
            end
            S_FULL: begin
                // no change until exit occurs
            end
            default: begin end
        endcase

        // update previous sensor samples at clock edge
        prev_entry <= vehicle_entry_sensor;
        prev_exit  <= vehicle_exit_sensor;
    end
end

// outputs
assign available_spaces = avail_reg;
assign count_car = count_reg;
assign led_status = (avail_reg != 0);

// 7-seg mapping function
function automatic logic [6:0] seg7(input logic [3:0] d);
    // bit6 = A ... bit0 = G, 1 = segment on
    case (d)
        4'd0: seg7 = 7'b1111110; // 0
        4'd1: seg7 = 7'b0110000; // 1
        4'd2: seg7 = 7'b1101101; // 2
        4'd3: seg7 = 7'b1111001; // 3
        4'd4: seg7 = 7'b0110011; // 4
        4'd5: seg7 = 7'b1011011; // 5
        4'd6: seg7 = 7'b1011111; // 6
        4'd7: seg7 = 7'b1110000; // 7
        4'd8: seg7 = 7'b1111111; // 8
        4'd9: seg7 = 7'b1111011; // 9
        default: seg7 = 7'b0000000;
    endcase
endfunction

// compute digits
logic [6:0] avail_tens, avail_units, count_tens, count_units;
logic [15:0] avail_val_ext, count_val_ext; // extended to compute /10 safely
logic [3:0] av_t, av_u, ct_t, ct_u;

always_comb begin
    // zero-extend into larger vectors to avoid width-expansion warnings
    avail_val_ext = { {(16-WIDTH){1'b0}}, avail_reg };
    count_val_ext = { {(16-WIDTH){1'b0}}, count_reg };

    /* verilator lint_off WIDTHTRUNC */
    av_t = avail_val_ext / 10;
    av_u = avail_val_ext % 10;
    ct_t = count_val_ext / 10;
    ct_u = count_val_ext % 10;
    /* verilator lint_on WIDTHTRUNC */

    avail_tens  = seg7(av_t);
    avail_units = seg7(av_u);
    count_tens  = seg7(ct_t);
    count_units = seg7(ct_u);
end

assign seven_seg_display_available_tens  = avail_tens;
assign seven_seg_display_available_units = avail_units;
assign seven_seg_display_count_tens      = count_tens;
assign seven_seg_display_count_units     = count_units;

endmodule
