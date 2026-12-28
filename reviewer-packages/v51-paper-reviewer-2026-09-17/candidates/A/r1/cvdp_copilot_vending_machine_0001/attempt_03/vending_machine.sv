//! ---
//! spec_md: doc/specs/vending_machine.md
//! tags: [vending, fsm, coins]
//! refs:
//!   - "Public contract v3"
//! ---
//!
//!  Simple vending machine: select an item (1..4), insert coins (1,2,5,10),
//!  dispense item, return change, handle cancel and errors. Resets to IDLE on rst.
/// Top-level vending machine module.
///
/// Implements the FSM for selection, payment, dispensing, and refunds.
module vending_machine #(
  localparam int IDLE = 0,
  localparam int ITEM_SELECTION = 1,
  localparam int PAYMENT_VALIDATION = 2,
  localparam int DISPENSING_ITEM = 3,
  localparam int RETURN_CHANGE = 4,
  localparam int RETURN_MONEY = 5
) (
  input logic clk,
  input logic rst,
  input logic item_button,
  input logic [2:0] item_selected,
  input logic [3:0] coin_input,
  input logic cancel,
  output logic dispense_item,
  output logic return_change,
  output logic [4:0] item_price,
  output logic [4:0] change_amount,
  output logic [2:0] dispense_item_id,
  output logic error,
  output logic return_money
);

  logic item_button_rise;
  logic cancel_rise;
  logic [5:0] total_paid;
  logic [5:0] change_calc;
  // Inputs
  // rising-edge toggled
  // 1..4 valid
  // coin value: 1,2,5,10 (0 = no coin)
  // rising-edge toggled
  // Outputs (1-cycle pulses use pipe_reg<...,1>)
  // Internal state encoding
  // Internal registers
  logic [31:0] state_r;
  logic prev_item_button;
  logic prev_cancel;
  logic [2:0] selected_item;
  logic [4:0] price_r;
  logic [5:0] coins_accum;
  // supports sums up to 63
  logic [3:0] last_coin;
  logic pending_force_return;
  // causes RETURN_MONEY to pulse return_money even if accum==0
  // combinational edge detectors (module-scope lets)
  assign item_button_rise = item_button && !prev_item_button;
  assign cancel_rise = cancel && !prev_cancel;
  // combinational helpers
  assign total_paid = (6 > 4 ? 6 : 4)'(coins_accum + last_coin);
  assign change_calc = 6'(total_paid - 6'(price_r));
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      change_amount <= 0;
      coins_accum <= 0;
      dispense_item <= 0;
      dispense_item_id <= 0;
      error <= 0;
      item_price <= 0;
      last_coin <= 0;
      pending_force_return <= 0;
      prev_cancel <= 0;
      prev_item_button <= 0;
      price_r <= 0;
      return_change <= 0;
      return_money <= 0;
      selected_item <= 0;
      state_r <= IDLE;
    end else begin
      // default-clear one-cycle pulse outputs each cycle; they are scheduled
      // by writing '1' in the previous cycle. Clearing here ensures a single
      // cycle pulse when we set them conditionally below.
      dispense_item <= 0;
      return_change <= 0;
      error <= 0;
      return_money <= 0;
      // state machine (if/elsif style)
      if (state_r == IDLE) begin
        // start selection on item_button rising edge
        if (item_button_rise) begin
          state_r <= ITEM_SELECTION;
          selected_item <= 0;
          price_r <= 0;
          coins_accum <= 0;
          pending_force_return <= 0;
        end else if (coin_input != 0) begin
          // coin inserted without selection: error then go to RETURN_MONEY
          error <= 1;
          state_r <= RETURN_MONEY;
          pending_force_return <= 1;
        end
      end else if (state_r == ITEM_SELECTION) begin
        // force a return_money pulse next cycle
        if (cancel_rise) begin
          // cancel during selection: error then refund
          error <= 1;
          state_r <= RETURN_MONEY;
          pending_force_return <= coins_accum > 0;
        end else if (item_selected != 0) begin
          // validate item id (1..4 valid). Other nonzero IDs (5..7) are invalid
          if (item_selected == 1 || item_selected == 2 || item_selected == 3 || item_selected == 4) begin
            selected_item <= item_selected;
            // prices: 1->5, 2->10, 3->15, 4->20
            if (item_selected == 1) begin
              price_r <= 5;
              item_price <= 5;
            end else if (item_selected == 2) begin
              price_r <= 10;
              item_price <= 10;
            end else if (item_selected == 3) begin
              price_r <= 15;
              item_price <= 15;
            end else begin
              price_r <= 20;
              item_price <= 20;
            end
            // move to payment
            state_r <= PAYMENT_VALIDATION;
          end else begin
            // invalid selection: error then refund
            error <= 1;
            state_r <= RETURN_MONEY;
            pending_force_return <= coins_accum > 0;
          end
        end
      end else if (state_r == PAYMENT_VALIDATION) begin
        if (cancel_rise) begin
          error <= 1;
          state_r <= RETURN_MONEY;
          pending_force_return <= coins_accum > 0;
        end else if (coin_input != 0) begin
          // validate coin values: 1,2,5,10
          if (coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10) begin
            // record the last coin and update accumulator
            last_coin <= coin_input;
            coins_accum <= (6 > 4 ? 6 : 4)'(coins_accum + coin_input);
            // once enough, go dispense: schedule a DISPENSE pulse to appear next cycle
            if ((6 > 4 ? 6 : 4)'(coins_accum + coin_input) >= 6'(price_r)) begin
              // schedule the dispense pulse (pipe_reg latency makes it visible next cycle)
              dispense_item <= 1;
              dispense_item_id <= item_selected;
              state_r <= DISPENSING_ITEM;
            end
          end else begin
            // invalid coin: error + immediate return_money, reset to IDLE
            error <= 1;
            return_money <= 1;
            // clear transaction state
            coins_accum <= 0;
            price_r <= 0;
            selected_item <= 0;
            state_r <= IDLE;
          end
        end
      end else if (state_r == DISPENSING_ITEM) begin
        // compute change based on the accepted last_coin + current accumulated value
        if (total_paid >= 6'(price_r)) begin
          if (change_calc != 0) begin
            // present change_amount next cycle when RETURN_CHANGE pulses
            change_amount <= 5'(change_calc);
            state_r <= RETURN_CHANGE;
          end else begin
            // no change: clear and return to IDLE
            coins_accum <= 0;
            price_r <= 0;
            selected_item <= 0;
            last_coin <= 0;
            state_r <= IDLE;
          end
        end else begin
          // defensive: if somehow less, go back to payment
          state_r <= PAYMENT_VALIDATION;
        end
      end else if (state_r == RETURN_CHANGE) begin
        // pulse return_change with change_amount (already set)
        return_change <= 1;
        // clear transaction and go IDLE
        coins_accum <= 0;
        price_r <= 0;
        selected_item <= 0;
        state_r <= IDLE;
      end else if (state_r == RETURN_MONEY) begin
        // return all accumulated money (or force a pulse if flagged)
        if (coins_accum > 0 || pending_force_return) begin
          return_money <= 1;
        end
        // after returning, clear and go IDLE
        coins_accum <= 0;
        price_r <= 0;
        selected_item <= 0;
        pending_force_return <= 0;
        state_r <= IDLE;
      end
      // update edge-detectors at end of cycle
      prev_item_button <= item_button;
      prev_cancel <= cancel;
    end
  end

endmodule

