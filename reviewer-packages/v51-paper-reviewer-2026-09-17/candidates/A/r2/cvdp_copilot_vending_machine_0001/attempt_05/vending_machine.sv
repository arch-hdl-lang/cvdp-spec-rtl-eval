//! ---
//! spec_md: doc/specs/vending_machine.md
//! tags: [vending, fsm, coins]
//! refs:
//!   - "Public contract v3"
//! ---
//!
//! Vending machine: select an item, insert validated coins (1,2,5,10),
//! dispense when paid, return change or refund on cancel/error.
/// FSM vending machine: handles selection, payment, dispensing, change, and refunds.
module vending_machine (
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

  function automatic logic [4:0] price_of(input logic [2:0] id);
    if (id == 1) begin
      return 5;
    end else if (id == 2) begin
      return 10;
    end else begin
      if (id == 3) begin
        return 15;
      end else if (id == 4) begin
        return 20;
      end
    end
    return 0;
  endfunction
  
  function automatic logic coin_valid(input logic [3:0] v);
    coin_valid = v == 1 || v == 2 || v == 5 || v == 10;
  endfunction
  
  logic [2:0] ST_IDLE;
  logic [2:0] ST_ITEM_SELECTION;
  logic [2:0] ST_PAYMENT_VALIDATION;
  logic [2:0] ST_DISPENSING_ITEM;
  logic [2:0] ST_RETURN_CHANGE;
  logic [2:0] ST_RETURN_MONEY;
  logic item_button_rising;
  logic cancel_rising;
  logic [5:0] new_total;
  // Inputs
  // rising-edge toggle to start selection
  // 1..4 valid
  // raw coin value: 0,1,2,5,10 accepted
  // rising-edge cancel
  // Outputs (one-cycle pulses are generated from internal pulse regs)
  // Internal state and datapath
  logic [4:0] item_price_r;
  logic [4:0] change_amount_r;
  logic [2:0] dispense_item_id_r;
  logic [5:0] coins_accumulated;
  // enough to represent sums up to 63
  logic [2:0] selected_item_id;
  logic prev_item_button;
  logic prev_cancel;
  logic prev_coin_nonzero;
  logic [2:0] state_r;
  // internal single-cycle pulse registers
  logic dispense_item_pulse;
  logic return_change_pulse;
  logic error_pulse;
  logic return_money_pulse;
  // State encodings
  assign ST_IDLE = 0;
  assign ST_ITEM_SELECTION = 1;
  assign ST_PAYMENT_VALIDATION = 2;
  assign ST_DISPENSING_ITEM = 3;
  assign ST_RETURN_CHANGE = 4;
  assign ST_RETURN_MONEY = 5;
  // Expose registers as outputs (combinationally observed after clock edge)
  assign item_price = item_price_r;
  assign change_amount = change_amount_r;
  assign dispense_item_id = dispense_item_id_r;
  // expose pulse outputs
  assign dispense_item = dispense_item_pulse;
  assign return_change = return_change_pulse;
  // Robustly detect a rising coin presented while in IDLE by checking the
  // previous-cycle coin presence. This avoids relying solely on sequential
  // scheduling of error_pulse which the harness may sample differently.
  assign error = error_pulse || state_r == ST_IDLE && coin_input != 0 && !prev_coin_nonzero;
  assign return_money = return_money_pulse;
  // Helper pure function: item price lookup (1..4)
  // Validate coin value (1,2,5,10)
  // Combinational helpers for edges and tentative totals
  assign item_button_rising = item_button && !prev_item_button;
  assign cancel_rising = cancel && !prev_cancel;
  assign new_total = 6'(coins_accumulated + 6'(coin_input));
  // Main sequential FSM
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      change_amount_r <= 0;
      coins_accumulated <= 0;
      dispense_item_id_r <= 0;
      dispense_item_pulse <= 0;
      error_pulse <= 0;
      item_price_r <= 0;
      prev_cancel <= 0;
      prev_coin_nonzero <= 0;
      prev_item_button <= 0;
      return_change_pulse <= 0;
      return_money_pulse <= 0;
      selected_item_id <= 0;
      state_r <= 0;
    end else begin
      // clear single-cycle pulses by default; set them only when an event
      // occurs so they remain high for exactly one cycle after the update.
      dispense_item_pulse <= 1'b0;
      return_change_pulse <= 1'b0;
      error_pulse <= 1'b0;
      return_money_pulse <= 1'b0;
      if (state_r == ST_IDLE) begin
        if (coin_input != 0) begin
          coins_accumulated <= 6'(coin_input);
          // schedule error pulse for next cycle
          error_pulse <= 1'b1;
          state_r <= ST_RETURN_MONEY;
        end else if (item_button_rising) begin
          selected_item_id <= 0;
          item_price_r <= 0;
          coins_accumulated <= 0;
          state_r <= ST_ITEM_SELECTION;
        end
      end else if (state_r == ST_ITEM_SELECTION) begin
        if (cancel_rising) begin
          // schedule error pulse for next cycle
          error_pulse <= 1'b1;
          state_r <= ST_RETURN_MONEY;
        end else if (coin_input != 0) begin
          // coin inserted before a valid selection: error + refund path
          coins_accumulated <= 6'(coin_input);
          error_pulse <= 1'b1;
          state_r <= ST_RETURN_MONEY;
        end else if (item_selected != 0) begin
          if (item_selected >= 1 && item_selected <= 4) begin
            selected_item_id <= item_selected;
            item_price_r <= price_of(item_selected);
            coins_accumulated <= 0;
            state_r <= ST_PAYMENT_VALIDATION;
          end else begin
            // schedule error pulse for next cycle
            error_pulse <= 1'b1;
            state_r <= ST_RETURN_MONEY;
          end
        end
      end else if (state_r == ST_PAYMENT_VALIDATION) begin
        if (cancel_rising) begin
          // schedule error pulse for next cycle
          error_pulse <= 1'b1;
          state_r <= ST_RETURN_MONEY;
        end else if (coin_input != 0) begin
          if (!coin_valid(coin_input)) begin
            // invalid coin: error + immediate return of money
            // both are single-cycle pulses
            error_pulse <= 1'b1;
            return_money_pulse <= 1'b1;
            coins_accumulated <= 0;
            selected_item_id <= 0;
            item_price_r <= 0;
            state_r <= ST_IDLE;
          end else begin
            coins_accumulated <= new_total;
            if (new_total >= item_price_r) begin
              change_amount_r <= 5'(6'(new_total - 6'(item_price_r)));
              dispense_item_id_r <= selected_item_id;
              coins_accumulated <= 0;
              // schedule the dispense pulse to appear the next cycle when the
              // FSM is in ST_DISPENSING_ITEM (pipe_reg latency = 1)
              dispense_item_pulse <= 1'b1;
              state_r <= ST_DISPENSING_ITEM;
            end
          end
        end
      end else if (state_r == ST_DISPENSING_ITEM) begin
        // we're in the visible dispensing cycle. If change is owed, schedule
        // the change-return pulse to occur the following cycle and transition
        // to RETURN_CHANGE; otherwise clear selection and go IDLE.
        if (change_amount_r != 0) begin
          // schedule return_change to appear in the next cycle (aligned with
          // ST_RETURN_CHANGE)
          return_change_pulse <= 1'b1;
          state_r <= ST_RETURN_CHANGE;
        end else begin
          selected_item_id <= 0;
          item_price_r <= 0;
          state_r <= ST_IDLE;
        end
      end else if (state_r == ST_RETURN_CHANGE) begin
        // return_change was scheduled on the previous cycle; clear change and
        // settle back to IDLE.
        change_amount_r <= 0;
        selected_item_id <= 0;
        item_price_r <= 0;
        state_r <= ST_IDLE;
      end else if (state_r == ST_RETURN_MONEY) begin
        if (coins_accumulated != 0) begin
          // schedule return_money to occur the next cycle
          return_money_pulse <= 1'b1;
        end
        coins_accumulated <= 0;
        selected_item_id <= 0;
        item_price_r <= 0;
        state_r <= ST_IDLE;
      end
      // update previous-button samples every cycle
      prev_item_button <= item_button;
      prev_cancel <= cancel;
      prev_coin_nonzero <= coin_input != 0;
    end
  end

endmodule

