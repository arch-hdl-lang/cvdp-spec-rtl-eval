// vending_machine.sv
module vending_machine(
    input  logic clk,
    input  logic rst, // async active-high
    input  logic item_button,
    input  logic [2:0] item_selected,
    input  logic [3:0] coin_input,
    input  logic cancel,

    output logic dispense_item,
    output logic return_change,
    output logic [4:0] item_price,
    output logic [4:0] change_amount,
    output logic [2:0] dispense_item_id,
    output logic error,
    output logic return_money
);

// States
typedef enum logic [2:0] {
    S_IDLE = 3'd0,
    S_ITEM_SELECTION = 3'd1,
    S_PAYMENT = 3'd2,
    S_DISPENSE = 3'd3,
    S_RETURN_CHANGE = 3'd4,
    S_RETURN_MONEY = 3'd5
} state_t;

state_t state;

// Internal registers
logic [7:0] coins_accum;
logic [4:0] item_price_reg;
logic [4:0] change_amount_reg;
logic [2:0] selected_item_reg;

logic prev_item_button;
logic prev_cancel;

logic dispense_item_reg;
logic return_change_reg;
logic error_reg;
logic return_money_reg;
logic [2:0] dispense_item_id_reg;
// edge detect signals (combinational)
logic item_button_rise;
logic cancel_rise;

// combinational edge detect
assign item_button_rise = item_button & ~prev_item_button;
assign cancel_rise = cancel & ~prev_cancel;
// combinational helpers for sums/diffs
logic [7:0] sum_w;
logic [7:0] diff_w;
assign sum_w = coins_accum + {4'd0, coin_input};
assign diff_w = sum_w - {3'd0, item_price_reg};

// Output assignments
assign dispense_item = dispense_item_reg;
assign return_change = return_change_reg;
assign item_price = item_price_reg;
assign change_amount = change_amount_reg;
assign dispense_item_id = dispense_item_id_reg;
assign error = error_reg;
assign return_money = return_money_reg;

// Asynchronous reset and sequential logic
always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= S_IDLE;
        coins_accum <= 0;
        item_price_reg <= 0;
        change_amount_reg <= 0;
        selected_item_reg <= 3'b000;

        prev_item_button <= 1'b0;
        prev_cancel <= 1'b0;

        dispense_item_reg <= 1'b0;
        return_change_reg <= 1'b0;
        error_reg <= 1'b0;
        return_money_reg <= 1'b0;
        dispense_item_id_reg <= 3'b000;
    end else begin
        // default: clear one-cycle outputs each clock
        dispense_item_reg <= 1'b0;
        return_change_reg <= 1'b0;
        error_reg <= 1'b0;
        return_money_reg <= 1'b0;
        change_amount_reg <= change_amount_reg; // keep until explicitly changed
        dispense_item_id_reg <= dispense_item_id_reg;

        // default next state action: remain
        case (state)
            S_IDLE: begin
                // pressing item_button moves to selection
                if (item_button_rise) begin
                    state <= S_ITEM_SELECTION;
                    // clear selection context
                    selected_item_reg <= 3'b000;
                    item_price_reg <= 5'd0;
                    coins_accum <= 8'd0;
                    change_amount_reg <= 5'd0;
                end else if (coin_input != 4'd0) begin
                    // coin inserted without selection -> capture coin, error now, refund next cycle
                    coins_accum <= {4'd0, coin_input};
                    error_reg <= 1'b1;
                    state <= S_RETURN_MONEY;
                end
            end

            S_ITEM_SELECTION: begin
                if (cancel_rise) begin
                    // cancel before selection
                    error_reg <= 1'b1;
                    state <= S_RETURN_MONEY;
                end else if (item_selected != 3'd0) begin
                    // immediate check of selection
                    if (item_selected >= 3'd1 && item_selected <= 3'd4) begin
                        selected_item_reg <= item_selected;
                        // set price: 1->5,2->10,3->15,4->20
                        unique case (item_selected)
                            3'd1: item_price_reg <= 5'd5;
                            3'd2: item_price_reg <= 5'd10;
                            3'd3: item_price_reg <= 5'd15;
                            3'd4: item_price_reg <= 5'd20;
                            default: item_price_reg <= 5'd0;
                        endcase
                        coins_accum <= 8'd0;
                        change_amount_reg <= 5'd0;
                        state <= S_PAYMENT;
                    end else begin
                        // invalid item id
                        error_reg <= 1'b1;
                        state <= S_RETURN_MONEY;
                    end
                end else if (coin_input != 4'd0) begin
                    // inserting coins before selecting an item -> capture and refund
                    coins_accum <= {4'd0, coin_input};
                    error_reg <= 1'b1;
                    state <= S_RETURN_MONEY;
                end
            end

            S_PAYMENT: begin
                if (cancel_rise) begin
                    error_reg <= 1'b1;
                    state <= S_RETURN_MONEY;
                end else if (coin_input != 4'd0) begin
                    // validate coin
                    if (!((coin_input == 4'd1) || (coin_input == 4'd2) || (coin_input == 4'd5) || (coin_input == 4'd10))) begin
                        // invalid coin: error and return money this same cycle, then reset to IDLE
                        error_reg <= 1'b1;
                        return_money_reg <= 1'b1;
                        coins_accum <= 8'd0;
                        item_price_reg <= 5'd0;
                        selected_item_reg <= 3'd0;
                        state <= S_IDLE;
                    end else begin
                        // valid coin: accumulate and check
                        coins_accum <= sum_w;
                        if (sum_w >= {3'd0, item_price_reg}) begin
                            // dispense now
                            dispense_item_reg <= 1'b1;
                            dispense_item_id_reg <= selected_item_reg;
                            // compute change if any
                            if (diff_w > 0) begin
                                change_amount_reg <= diff_w[4:0];
                                state <= S_RETURN_CHANGE;
                            end else begin
                                // no change, finish transaction
                                // clear accumulated
                                coins_accum <= 8'd0;
                                item_price_reg <= 5'd0;
                                selected_item_reg <= 3'd0;
                                state <= S_IDLE;
                            end
                        end
                    end
                end
            end

            S_RETURN_CHANGE: begin
                // return change for one cycle
                return_change_reg <= 1'b1;
                // after returning change, go idle and clear
                coins_accum <= 8'd0;
                item_price_reg <= 5'd0;
                selected_item_reg <= 3'd0;
                state <= S_IDLE;
            end

            S_RETURN_MONEY: begin
                // On entry to this state, we should return any accumulated money.
                if (coins_accum > 0) begin
                    return_money_reg <= 1'b1;
                end else begin
                    // If there was no money, still follow protocol: return_money only if >0
                    return_money_reg <= 1'b0;
                end
                // clear and go idle next cycle
                coins_accum <= 8'd0;
                item_price_reg <= 5'd0;
                selected_item_reg <= 3'd0;
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
            end
        endcase

        // update previous edge detectors at end of cycle
        prev_item_button <= item_button;
        prev_cancel <= cancel;
    end
end

endmodule
