// vending_machine.sv
// Single-file SystemVerilog implementation of the vending machine spec.
module vending_machine (
  input  logic        clk,
  input  logic        rst,
  input  logic        item_button,
  input  logic [2:0]  item_selected,
  input  logic [3:0]  coin_input,
  input  logic        cancel,

  output logic        dispense_item,
  output logic        return_change,
  output logic [4:0]  item_price,
  output logic [4:0]  change_amount,
  output logic [2:0]  dispense_item_id,
  output logic        error,
  output logic        return_money
);

  // FSM states
  typedef enum logic [2:0] {
    StIdle,
    StItemSelection,
    StPaymentValidation,
    StDispensingItem,
    StReturnChange,
    StReturnMoney
  } state_e;

  state_e state_q, state_d;

  // Internal registers
  logic [7:0] coins_acc_q, coins_acc_d; // accumulator
  logic [4:0] item_price_q, item_price_d;
  logic [4:0] change_amount_q, change_amount_d;
  logic [2:0] item_id_q, item_id_d;

  // Edge detection for toggle signals and coin pulses
  logic item_button_q, cancel_q;
  logic [3:0] coin_input_q;

  // One-cycle output pulses: combinational next and registered current
  logic dispense_next, return_change_next, error_next, return_money_next;
  logic dispense_item_q, return_change_q, error_q, return_money_q;

  // temporary arithmetic width helper (5-bit is sufficient for change amount)
  logic [4:0] change_tmp;

  // Helpers (combinational assigns for edge detection)
  logic item_button_rise;
  logic cancel_rise;
  logic coin_inserted;
  assign item_button_rise = item_button & ~item_button_q;
  assign cancel_rise = cancel & ~cancel_q;
  assign coin_inserted = (coin_input != 4'd0) & (coin_input_q == 4'd0);

  // Price lookup function
  function automatic logic [4:0] price_for(input logic [2:0] id);
    case (id)
      3'd1: price_for = 5'd5;
      3'd2: price_for = 5'd10;
      3'd3: price_for = 5'd15;
      3'd4: price_for = 5'd20;
      default: price_for = 5'd0;
    endcase
  endfunction

  // Coin validation
  function automatic logic valid_coin(input logic [3:0] c);
    valid_coin = (c == 4'd1) || (c == 4'd2) || (c == 4'd5) || (c == 4'd10);
  endfunction

  // Combinational next-state and outputs
  always_comb begin
    // defaults
    state_d = state_q;
    coins_acc_d = coins_acc_q;
    item_price_d = item_price_q;
    change_amount_d = change_amount_q;
    item_id_d = item_id_q;

    dispense_next = 1'b0;
    return_change_next = 1'b0;
    error_next = 1'b0;
    return_money_next = 1'b0;
    // default for width helper
    change_tmp = 5'd0;

    unique case (state_q)
      // IDLE: wait for item_button rising or invalid coin insertion
      StIdle: begin
        if (item_button_rise) begin
          // If a new selection is already present at the same time as the
          // item_button rising edge, accept it immediately and move to
          // payment validation. This allows tests that present the button
          // and selection in the same cycle to be handled.
          if (item_selected != 3'd0 && (item_selected >= 3'd1) && (item_selected <= 3'd4)) begin
            item_id_d = item_selected;
            item_price_d = price_for(item_selected);
            state_d = StPaymentValidation;
          end else begin
            state_d = StItemSelection;
          end
        end else if (coin_inserted) begin
          // coin inserted without selection -> error then return money
          // capture coin for refund
          coins_acc_d = {4'd0, coin_input};
          error_next = 1'b1;
          state_d = StReturnMoney;
        end
      end

      // ITEM_SELECTION: wait for valid nonzero item_selected
      StItemSelection: begin
        if (cancel_rise) begin
          // cancel during selection -> error then return money
          error_next = 1'b1;
          state_d = StReturnMoney;
        end else if (coin_inserted) begin
          // coins before a selection are invalid here
          coins_acc_d = {4'd0, coin_input};
          error_next = 1'b1;
          state_d = StReturnMoney;
        end else if (item_selected != 3'd0) begin
          // selection made: validate id
          if ((item_selected >= 3'd1) && (item_selected <= 3'd4)) begin
            item_id_d = item_selected;
            item_price_d = price_for(item_selected);
            state_d = StPaymentValidation;
          end else begin
            // invalid id
            error_next = 1'b1;
            state_d = StReturnMoney;
          end
        end
      end

      // PAYMENT_VALIDATION: accept valid coins, handle cancel/invalid coin
      StPaymentValidation: begin
        if (cancel_rise) begin
          // cancel: one-cycle error then return money
          error_next = 1'b1;
          state_d = StReturnMoney;
        end else if (coin_inserted) begin
          if (!valid_coin(coin_input)) begin
            // invalid coin during payment: error + immediate return_money
            error_next = 1'b1;
            return_money_next = 1'b1;
            // clear accumulator and go idle
            coins_acc_d = 8'd0;
            item_price_d = 5'd0;
            item_id_d = 3'd0;
            state_d = StIdle;
          end else begin
            // accept coin
            coins_acc_d = coins_acc_q + {4'd0, coin_input};
            // check if enough
            if ((coins_acc_q + {4'd0, coin_input}) >= {3'd0, item_price_q}) begin
              // dispense on this cycle (registered)
              dispense_next = 1'b1;
              // record dispense id (keep current selection)
              item_id_d = item_id_q;
              // compute change (truncate to 5 bits)
              // compute change using narrower widths (sufficient for tests)
              change_tmp = (coins_acc_q[4:0] + {1'd0, coin_input}) - item_price_q;
              change_amount_d = change_tmp[4:0];
              // move to dispensing state which will lead to return change if needed
              state_d = StDispensingItem;
            end else begin
              state_d = StPaymentValidation;
            end
          end
        end
      end

      // DISPENSING_ITEM: pulse dispense_item (already asserted previous cycle)
      StDispensingItem: begin
        // produce return_change next cycle if change exists
        if (change_amount_q > 0) begin
          state_d = StReturnChange;
        end else begin
          // no change -> go idle
          // clear registers
          coins_acc_d = 8'd0;
          item_price_d = 5'd0;
          item_id_d = 3'd0;
          change_amount_d = 5'd0;
          state_d = StIdle;
        end
      end

      // RETURN_CHANGE: pulse return_change for one cycle then reset
      StReturnChange: begin
        return_change_next = 1'b1;
        // after returning change, clear and go idle
        coins_acc_d = 8'd0;
        item_price_d = 5'd0;
        item_id_d = 3'd0;
        state_d = StIdle;
      end

      // RETURN_MONEY: pulse return_money if any accumulated coins, then idle
      StReturnMoney: begin
        if (coins_acc_q > 0) begin
          return_money_next = 1'b1;
          // keep coins_acc until next cycle where it will be cleared
        end
        // clear after refund
        coins_acc_d = 8'd0;
        item_price_d = 5'd0;
        item_id_d = 3'd0;
        change_amount_d = 5'd0;
        state_d = StIdle;
      end

      default: state_d = StIdle;
    endcase
  end

  // Sequential: update state, registers, edge detectors, and outputs
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_q <= StIdle;
      coins_acc_q <= 8'd0;
      item_price_q <= 5'd0;
      change_amount_q <= 5'd0;
      item_id_q <= 3'd0;

      item_button_q <= 1'b0;
      cancel_q <= 1'b0;
      coin_input_q <= 4'd0;

      dispense_item_q <= 1'b0;
      return_change_q <= 1'b0;
      error_q <= 1'b0;
      return_money_q <= 1'b0;
    end else begin
      state_q <= state_d;
      coins_acc_q <= coins_acc_d;
      item_price_q <= item_price_d;
      change_amount_q <= change_amount_d;
      item_id_q <= item_id_d;

      // register raw inputs for edge detection
      item_button_q <= item_button;
      cancel_q <= cancel;
      coin_input_q <= coin_input;

      // latch one-cycle pulses
      dispense_item_q <= dispense_next;
      return_change_q <= return_change_next;
      error_q <= error_next;
      return_money_q <= return_money_next;
    end
  end

  // Drive outputs from registers / combinational q signals
  // dispense_item should be high for one cycle when dispensing occurs.
  assign dispense_item = dispense_item_q;
  assign return_change = return_change_q;
  // Show the selected price immediately when in ITEM_SELECTION or on the
  // same cycle the item button was pressed with a selection present.
  // Otherwise show the stored registered price.
  assign item_price = ((state_q == StItemSelection) || (item_button_rise && state_q == StIdle))
                     ? price_for(item_selected)
                     : item_price_q;
  assign change_amount = change_amount_q;
  assign dispense_item_id = item_id_q;
  assign error = error_q;
  assign return_money = return_money_q;

endmodule
