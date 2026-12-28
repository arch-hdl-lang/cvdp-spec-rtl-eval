module digital_dice_roller (
    input  logic       clk,
    input  logic       reset_n,
    input  logic       button,
    output logic [2:0] dice_value
);

    // Advance dice_value on each rising edge when button is HIGH.
    // Asynchronous active-low reset forces dice_value to 0 immediately.
    always_ff @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            dice_value <= 3'b000; // immediate on async reset
        end else begin
            if (button) begin
                // 0 -> 1 on first roll after reset; wrap 6 -> 1.
                if (dice_value == 3'd6 || dice_value == 3'd0)
                    dice_value <= 3'd1;
                else
                    dice_value <= dice_value + 3'd1;
            end else begin
                // Hold last shown value when button is LOW.
                dice_value <= dice_value;
            end
        end
    end

endmodule
