// digital_dice_roller.sv
// Top-level module: digital_dice_roller
// Async active-low reset. On each rising clk while button==1 advance value: 0->1->2..6->1

module digital_dice_roller (
    input  logic clk,
    input  logic reset_n, // asynchronous active LOW
    input  logic button,
    output logic [2:0] dice_value
);

    // FSM states
    localparam logic IDLE    = 1'b0;
    localparam logic ROLLING = 1'b1;

    logic state;

    // Sequential logic with asynchronous active-low reset
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= IDLE;
            dice_value <= 3'd0; // reset overrides button
        end else begin
            case (state)
                IDLE: begin
                    if (button) begin
                        state <= ROLLING;
                        // advance on the clock where button is sampled HIGH
                        dice_value <= (dice_value == 3'd6) ? 3'd1 : (dice_value + 3'd1);
                    end else begin
                        state <= IDLE;
                        // hold dice_value
                    end
                end

                ROLLING: begin
                    if (button) begin
                        state <= ROLLING;
                        dice_value <= (dice_value == 3'd6) ? 3'd1 : (dice_value + 3'd1);
                    end else begin
                        state <= IDLE;
                        // hold dice_value (last value shown)
                    end
                end

                default: begin
                    state <= IDLE;
                    dice_value <= 3'd0;
                end
            endcase
        end
    end

endmodule
