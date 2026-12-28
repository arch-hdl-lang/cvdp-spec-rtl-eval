// digital_dice_roller.sv
// Top-level module: digital_dice_roller
// Asynchronous active-low reset. Counts 1..6 while button is HIGH on each rising clk.
module digital_dice_roller (
    input  logic clk,
    input  logic reset_n, // active low async reset
    input  logic button,
    output logic [2:0] dice_value
);

    // FSM states
    typedef enum logic { IDLE, ROLLING } state_t;
    state_t state_reg;

    // internal 3-bit counter
    logic [2:0] counter_reg;

    // Sequential logic: async reset, synchronous state and counter updates on posedge clk
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state_reg   <= IDLE;
            counter_reg <= 3'd0;
            dice_value  <= 3'd0;
        end else begin
            case (state_reg)
                IDLE: begin
                    if (button) begin
                        state_reg <= ROLLING;
                        // advance from 0->1 or n->n+1 (wrap 6->1)
                        if (counter_reg == 3'd6 || counter_reg == 3'd0) begin
                            counter_reg <= 3'd1;
                            dice_value  <= 3'd1;
                        end else begin
                            counter_reg <= counter_reg + 3'd1;
                            dice_value  <= counter_reg + 3'd1;
                        end
                    end else begin
                        state_reg <= IDLE;
                        // hold values
                        counter_reg <= counter_reg;
                        dice_value  <= dice_value;
                    end
                end

                ROLLING: begin
                    if (button) begin
                        state_reg <= ROLLING;
                        // advance and wrap
                        if (counter_reg == 3'd6 || counter_reg == 3'd0) begin
                            counter_reg <= 3'd1;
                            dice_value  <= 3'd1;
                        end else begin
                            counter_reg <= counter_reg + 3'd1;
                            dice_value  <= counter_reg + 3'd1;
                        end
                    end else begin
                        // button released: latch last displayed value and go to IDLE
                        state_reg <= IDLE;
                        counter_reg <= counter_reg; // keep last count
                        dice_value  <= dice_value;  // hold output
                    end
                end

                default: begin
                    state_reg   <= IDLE;
                    counter_reg <= 3'd0;
                    dice_value  <= 3'd0;
                end
            endcase
        end
    end

endmodule
