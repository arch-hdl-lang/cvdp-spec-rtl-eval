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

  typedef enum logic [2:0] {
    IDLE = 3'd0,
    ITEM_SELECTION = 3'd1,
    PAYMENT_VALIDATION = 3'd2,
    DISPENSING_ITEM = 3'd3,
    RETURN_CHANGE = 3'd4,
    RETURN_MONEY = 3'd5,
    CANCEL_ERROR = 3'd6
  } vending_machine_state_t;
  
  vending_machine_state_t state_r, state_next;
  
  logic prev_item_button;
  logic prev_cancel;
  logic error_r;
  logic return_money_r;
  logic refund_pending_r;
  logic [2:0] selected_item_r;
  logic [5:0] coins_accum_r;
  
  logic item_button_rise;
  assign item_button_rise = item_button && !prev_item_button;
  logic cancel_rise;
  assign cancel_rise = cancel && !prev_cancel;
  logic coin_nonzero;
  assign coin_nonzero = coin_input != 0;
  logic coin_is_valid;
  assign coin_is_valid = coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10;
  
  logic [4:0] item_price_r;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= IDLE;
      prev_item_button <= 1'b0;
      prev_cancel <= 1'b0;
      error_r <= 1'b0;
      return_money_r <= 1'b0;
      refund_pending_r <= 1'b0;
      selected_item_r <= 0;
      coins_accum_r <= 0;
    end else begin
      state_r <= state_next;
      // Ports
      // Internal registers
      // Edge detectors
      // Defaults
      // include latched one-cycle error pulse in the observable error output
      // include latched one-cycle return-money pulse when required
      // combinational map for selected item price
      prev_item_button <= item_button;
      prev_cancel <= cancel;
      // clear latched one-cycle error by default; specific transitions set it
      error_r <= 1'b0;
      // clear latched return-money by default; set on error paths when needed
      return_money_r <= 1'b0;
      // clear any scheduled refund flag by default
      refund_pending_r <= 1'b0;
      unique case (state_r)
        IDLE: begin
          // IDLE
          // inserting coins without selection is an error (will be latched and visible after edge)
          // when a valid coin is inserted without selection: latch an error now and
          // schedule a refund for the next cycle by setting refund_pending_r in seq.
          // latch one-cycle error when coins are inserted without a prior selection
          if (coin_nonzero && coin_is_valid) begin
            // valid coin inserted with no selection: pulse error and schedule refund next cycle
            error_r <= 1'b1;
            refund_pending_r <= 1'b1;
            coins_accum_r <= 6'(coin_input);
          end else if (coin_nonzero && !coin_is_valid) begin
            // invalid coin without selection: pulse error and request immediate return-money
            error_r <= 1'b1;
            return_money_r <= 1'b1;
            coins_accum_r <= 0;
          end else begin
            coins_accum_r <= 0;
          end
          selected_item_r <= 0;
        end
        ITEM_SELECTION: begin
          // ITEM_SELECTION
          if (cancel_rise) begin
            selected_item_r <= 0;
          end else if (item_selected != 0 && (item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4)) begin
            selected_item_r <= item_selected;
          end else begin
            selected_item_r <= selected_item_r;
          end
          // latch an error pulse when an invalid selection is sampled so it is visible after the clock edge
          if (item_selected != 0 && !(item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4)) begin
            error_r <= 1'b1;
          end
        end
        PAYMENT_VALIDATION: begin
          // PAYMENT_VALIDATION
          if (coin_nonzero && coin_is_valid) begin
            coins_accum_r <= 6'(coins_accum_r + 6'(coin_input));
          end else begin
            coins_accum_r <= coins_accum_r;
          end
          // latch coin-invalid error so it appears after the clock edge
          if (coin_nonzero && !coin_is_valid) begin
            error_r <= 1'b1;
            // request observable return-money in the same cycle when invalid coin is sampled
            return_money_r <= 1'b1;
          end
        end
        CANCEL_ERROR: begin
          // CANCEL_ERROR
          coins_accum_r <= coins_accum_r;
          selected_item_r <= selected_item_r;
          // pulse error on cancel path
          if (cancel_rise) begin
            error_r <= 1'b1;
          end
        end
        DISPENSING_ITEM: begin
          // DISPENSING_ITEM
          coins_accum_r <= coins_accum_r;
        end
        RETURN_CHANGE: begin
          // RETURN_CHANGE
          // keep coins_accum_r until the return-change cycle is observed by the tester;
          // clear accumulation when returning to IDLE so the observable return pulse
          // uses the pre-update value of coins_accum_r.
          selected_item_r <= 0;
        end
        RETURN_MONEY: begin
          // RETURN_MONEY
          // ensure that returns due to invalid selection or coin-insertion errors pulse the error output in the return cycle
          // keep coins_accum_r through this cycle so the tester observes the
          // return_money pulse with the correct amount. Clear accumulation when
          // returning to IDLE (IDLE state's seq will set coins_accum_r to 0).
          selected_item_r <= 0;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (item_button_rise) state_next = ITEM_SELECTION;
        else if (refund_pending_r) state_next = RETURN_MONEY;
      end
      ITEM_SELECTION: begin
        if (cancel_rise) state_next = RETURN_MONEY;
        else if (item_selected != 0 && (item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4)) state_next = PAYMENT_VALIDATION;
        else if (item_selected != 0 && !(item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4)) state_next = RETURN_MONEY;
      end
      PAYMENT_VALIDATION: begin
        if (cancel_rise) state_next = CANCEL_ERROR;
        else if (coin_nonzero && !coin_is_valid) state_next = IDLE;
        else if (coin_nonzero && coin_is_valid && coins_accum_r + 6'(coin_input) >= 6'(item_price_r)) state_next = DISPENSING_ITEM;
      end
      CANCEL_ERROR: begin
        state_next = RETURN_MONEY;
      end
      DISPENSING_ITEM: begin
        if (coins_accum_r >= 6'(item_price_r) && 6'(coins_accum_r - 6'(item_price_r)) != 0) state_next = RETURN_CHANGE;
        else if (coins_accum_r >= 6'(item_price_r) && 6'(coins_accum_r - 6'(item_price_r)) == 0) state_next = IDLE;
      end
      RETURN_CHANGE: begin
        state_next = IDLE;
      end
      RETURN_MONEY: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    dispense_item = 1'b0;
    return_change = 1'b0;
    item_price = 0;
    change_amount = 0;
    dispense_item_id = 0;
    error = 1'b0;
    error = error || error_r;
    return_money = 1'b0;
    return_money = return_money || return_money_r;
    case (selected_item_r)
      3'd1: begin
        item_price_r = 5;
      end
      3'd2: begin
        item_price_r = 10;
      end
      3'd3: begin
        item_price_r = 15;
      end
      3'd4: begin
        item_price_r = 20;
      end
      default: begin
        item_price_r = 0;
      end
    endcase
    unique case (state_r)
      IDLE: begin
        item_price = 0;
        if (coin_nonzero) begin
          if (coin_is_valid) begin
            error = 1'b1;
          end else begin
            error = 1'b1;
            return_money = 1'b1;
          end
        end
      end
      ITEM_SELECTION: begin
        item_price = 0;
        if (cancel_rise) begin
          error = 1'b1;
        end
        if (item_selected != 0) begin
          if (item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4) begin
            case (item_selected)
              3'd1: begin
                item_price = 5;
              end
              3'd2: begin
                item_price = 10;
              end
              3'd3: begin
                item_price = 15;
              end
              3'd4: begin
                item_price = 20;
              end
              default: begin
                item_price = 0;
              end
            endcase
          end else begin
            error = 1'b1;
          end
        end
      end
      PAYMENT_VALIDATION: begin
        item_price = item_price_r;
        dispense_item_id = selected_item_r;
        if (coin_nonzero) begin
          if (!coin_is_valid) begin
            error = 1'b1;
            return_money = 1'b1;
          end
        end
      end
      CANCEL_ERROR: begin
        error = 1'b1;
      end
      DISPENSING_ITEM: begin
        dispense_item = 1'b1;
        dispense_item_id = selected_item_r;
      end
      RETURN_CHANGE: begin
        return_change = 1'b1;
        change_amount = 5'(6'(coins_accum_r - 6'(item_price_r)));
      end
      RETURN_MONEY: begin
        if (coins_accum_r != 0) begin
          return_money = 1'b1;
        end
        item_price = 0;
        if (state_r == ITEM_SELECTION && item_selected != 0 && !(item_selected == 3'd1 || item_selected == 3'd2 || item_selected == 3'd3 || item_selected == 3'd4)) begin
          error = 1'b1;
        end
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) !rst |-> state_r < 7)
    else $fatal(1, "FSM ILLEGAL STATE: vending_machine.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_ITEM_SELECTION: cover property (@(posedge clk) state_r == ITEM_SELECTION);
  _auto_reach_PAYMENT_VALIDATION: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION);
  _auto_reach_DISPENSING_ITEM: cover property (@(posedge clk) state_r == DISPENSING_ITEM);
  _auto_reach_RETURN_CHANGE: cover property (@(posedge clk) state_r == RETURN_CHANGE);
  _auto_reach_RETURN_MONEY: cover property (@(posedge clk) state_r == RETURN_MONEY);
  _auto_reach_CANCEL_ERROR: cover property (@(posedge clk) state_r == CANCEL_ERROR);
  _auto_tr_IDLE_to_ITEM_SELECTION: cover property (@(posedge clk) state_r == IDLE && state_next == ITEM_SELECTION);
  _auto_tr_IDLE_to_RETURN_MONEY: cover property (@(posedge clk) state_r == IDLE && state_next == RETURN_MONEY);
  _auto_tr_ITEM_SELECTION_to_RETURN_MONEY: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == RETURN_MONEY);
  _auto_tr_ITEM_SELECTION_to_PAYMENT_VALIDATION: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == PAYMENT_VALIDATION);
  _auto_tr_ITEM_SELECTION_to_RETURN_MONEY_1: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == RETURN_MONEY);
  _auto_tr_PAYMENT_VALIDATION_to_CANCEL_ERROR: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == CANCEL_ERROR);
  _auto_tr_PAYMENT_VALIDATION_to_IDLE: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == IDLE);
  _auto_tr_PAYMENT_VALIDATION_to_DISPENSING_ITEM: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == DISPENSING_ITEM);
  _auto_tr_CANCEL_ERROR_to_RETURN_MONEY: cover property (@(posedge clk) state_r == CANCEL_ERROR && state_next == RETURN_MONEY);
  _auto_tr_DISPENSING_ITEM_to_RETURN_CHANGE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == RETURN_CHANGE);
  _auto_tr_DISPENSING_ITEM_to_IDLE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == IDLE);
  _auto_tr_RETURN_CHANGE_to_IDLE: cover property (@(posedge clk) state_r == RETURN_CHANGE && state_next == IDLE);
  _auto_tr_RETURN_MONEY_to_IDLE: cover property (@(posedge clk) state_r == RETURN_MONEY && state_next == IDLE);
  // synopsys translate_on

endmodule

