// Vending Machine ARCH HDL implementation (FSM-based)
// Implements FSM for item selection, coin insertion, dispensing, change return, and error handling.
module vending_machine #(
  parameter [4:0] PRICE1 = 5,
  parameter [4:0] PRICE2 = 10,
  parameter [4:0] PRICE3 = 15,
  parameter [4:0] PRICE4 = 20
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

  typedef enum logic [2:0] {
    IDLE = 3'd0,
    ITEM_SELECTION = 3'd1,
    PAYMENT_VALIDATION = 3'd2,
    DISPENSING_ITEM = 3'd3,
    RETURN_CHANGE = 3'd4,
    RETURN_MONEY = 3'd5
  } vending_machine_state_t;
  
  vending_machine_state_t state_r, state_next;
  
  logic prev_item_button;
  logic prev_cancel;
  logic [2:0] selected_id;
  logic [4:0] price_r;
  logic [5:0] coins_accum;
  logic [4:0] pending_change;
  logic dispense_item_r;
  logic return_change_r;
  logic [4:0] item_price_r;
  logic [4:0] change_amount_r;
  logic error_r;
  logic return_money_r;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= IDLE;
      prev_item_button <= 1'b0;
      prev_cancel <= 1'b0;
      selected_id <= 0;
      price_r <= 0;
      coins_accum <= 0;
      pending_change <= 0;
      dispense_item_r <= 1'b0;
      return_change_r <= 1'b0;
      item_price_r <= 0;
      change_amount_r <= 0;
      error_r <= 1'b0;
      return_money_r <= 1'b0;
    end else begin
      state_r <= state_next;
      // Ports
      // State list
      // default (reset) state
      // parameters for prices
      // datapath registers (async reset)
      // output registers (one-cycle pulses)
      // expose outputs from regs / combinational mapping
      // (driven from the default comb block so every state inherits them)
      // helper: price lookup is implemented inline where needed (functions not allowed at fsm scope)
      // default block: clear outputs and update edge history
      // default combinational outputs (all states inherit these defaults)
      // clear single-cycle pulses by default
      dispense_item_r <= 1'b0;
      return_change_r <= 1'b0;
      error_r <= 1'b0;
      return_money_r <= 1'b0;
      // update edge history for button/cancel (captures current inputs for next-cycle detection)
      prev_item_button <= item_button;
      prev_cancel <= cancel;
      unique case (state_r)
        IDLE: begin
          // IDLE state: wait for item_button rising or detect coin insertion without selection
          // if a coin is inserted while idle (no selection), raise an error this cycle
          // and transition to RETURN_MONEY to refund on the next cycle per contract
          if (coin_input != 0) begin
            error_r <= 1'b1;
          end
        end
        ITEM_SELECTION: begin
          // transitions: item_button rising -> ITEM_SELECTION; coin without selection -> RETURN_MONEY (error)
          // ITEM_SELECTION: accept a non-zero selection
          if (cancel && !prev_cancel) begin
            // cancel during selection: error and refund
            error_r <= 1'b1;
          end else if (item_selected != 0) begin
            // coins_accum likely zero but handled in RETURN_MONEY
            // transition handled below
            // validate selection and set price
            if (item_selected == 1) begin
              selected_id <= item_selected;
              price_r <= PRICE1;
              item_price_r <= PRICE1;
            end else if (item_selected == 2) begin
              selected_id <= item_selected;
              price_r <= PRICE2;
              item_price_r <= PRICE2;
            end else if (item_selected == 3) begin
              selected_id <= item_selected;
              price_r <= PRICE3;
              item_price_r <= PRICE3;
            end else if (item_selected == 4) begin
              selected_id <= item_selected;
              price_r <= PRICE4;
              item_price_r <= PRICE4;
            end else begin
              // invalid selection
              error_r <= 1'b1;
            end
          end
        end
        PAYMENT_VALIDATION: begin
          // transitions
          // PAYMENT_VALIDATION: accept valid coins, accumulate, check for completion
          if (cancel && !prev_cancel) begin
            error_r <= 1'b1;
          end else if (coin_input != 0) begin
            // go to RETURN_MONEY via transition below
            // validate coin values: 1,2,5,10
            if (coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10) begin
              // update accumulator
              coins_accum <= 6'(coins_accum + 6'(coin_input));
            end else begin
              // invalid coin: error + return_money this cycle and reset
              error_r <= 1'b1;
              return_money_r <= 1'b1;
              coins_accum <= 0;
              selected_id <= 0;
              price_r <= 0;
              item_price_r <= 0;
            end
          end
        end
        DISPENSING_ITEM: begin
          // transition to dispensing when accumulated (including this coin) meets price
          // require a valid non-zero price (selection made) and require the coin input to be valid
          // invalid coin branch handled by seq (sets return_money) and falls through to IDLE via transition
          // DISPENSING_ITEM: pulse dispense then either return change next cycle or go idle
          dispense_item_r <= 1'b1;
          // compute change (based on accumulated coins and price)
          // only compute non-wrapping difference when accumulated >= price
          if (6'(coins_accum) >= 6'(price_r)) begin
            pending_change <= 5'(6'(coins_accum) - 6'(price_r));
          end else begin
            pending_change <= 0;
          end
          // If there's no pending change, clear transaction registers so the machine does not
          // carry over accumulated coins into the next transaction (this was causing
          // spurious status pulses when a new selection was made immediately).
          if (pending_change == 0) begin
            // keep selected_id long enough for the dispense pulse to be visible this cycle
            coins_accum <= 0;
            pending_change <= 0;
            selected_id <= 0;
            price_r <= 0;
            item_price_r <= 0;
          end
        end
        RETURN_CHANGE: begin
          // RETURN_CHANGE: pulse return_change with change_amount, then reset
          return_change_r <= 1'b1;
          change_amount_r <= pending_change;
          // clear transaction
          coins_accum <= 0;
          pending_change <= 0;
          selected_id <= 0;
          price_r <= 0;
          item_price_r <= 0;
        end
        RETURN_MONEY: begin
          // RETURN_MONEY: pulse return_money if any accumulated, then reset
          if (coins_accum != 0) begin
            return_money_r <= 1'b1;
            change_amount_r <= 5'(coins_accum);
          end else begin
            change_amount_r <= 0;
          end
          // clear transaction
          coins_accum <= 0;
          pending_change <= 0;
          selected_id <= 0;
          price_r <= 0;
          item_price_r <= 0;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (item_button && !prev_item_button) state_next = ITEM_SELECTION;
        else if (coin_input != 0) state_next = RETURN_MONEY;
      end
      ITEM_SELECTION: begin
        if (item_selected == 1 || item_selected == 2 || item_selected == 3 || item_selected == 4) state_next = PAYMENT_VALIDATION;
        else if (item_selected != 0 && !(item_selected == 1 || item_selected == 2 || item_selected == 3 || item_selected == 4)) state_next = RETURN_MONEY;
        else if (cancel && !prev_cancel) state_next = RETURN_MONEY;
      end
      PAYMENT_VALIDATION: begin
        if (price_r != 0 && (coin_input != 0 && (coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10) && 6'(coins_accum + 6'(coin_input)) >= 6'(price_r) || coins_accum >= 6'(price_r))) state_next = DISPENSING_ITEM;
        else if (cancel && !prev_cancel) state_next = RETURN_MONEY;
        else if (coin_input != 0 && !(coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10)) state_next = IDLE;
      end
      DISPENSING_ITEM: begin
        if (pending_change != 0) state_next = RETURN_CHANGE;
        else if (pending_change == 0) state_next = IDLE;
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
    dispense_item = dispense_item_r;
    return_change = return_change_r;
    item_price = item_price_r;
    change_amount = change_amount_r;
    dispense_item_id = dispense_item_r ? selected_id : 0;
    error = error_r;
    return_money = return_money_r;
    unique case (state_r)
      IDLE: begin
      end
      ITEM_SELECTION: begin
      end
      PAYMENT_VALIDATION: begin
      end
      DISPENSING_ITEM: begin
      end
      RETURN_CHANGE: begin
      end
      RETURN_MONEY: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) !rst |-> state_r < 6)
    else $fatal(1, "FSM ILLEGAL STATE: vending_machine.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_ITEM_SELECTION: cover property (@(posedge clk) state_r == ITEM_SELECTION);
  _auto_reach_PAYMENT_VALIDATION: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION);
  _auto_reach_DISPENSING_ITEM: cover property (@(posedge clk) state_r == DISPENSING_ITEM);
  _auto_reach_RETURN_CHANGE: cover property (@(posedge clk) state_r == RETURN_CHANGE);
  _auto_reach_RETURN_MONEY: cover property (@(posedge clk) state_r == RETURN_MONEY);
  _auto_tr_IDLE_to_ITEM_SELECTION: cover property (@(posedge clk) state_r == IDLE && state_next == ITEM_SELECTION);
  _auto_tr_IDLE_to_RETURN_MONEY: cover property (@(posedge clk) state_r == IDLE && state_next == RETURN_MONEY);
  _auto_tr_ITEM_SELECTION_to_PAYMENT_VALIDATION: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == PAYMENT_VALIDATION);
  _auto_tr_ITEM_SELECTION_to_RETURN_MONEY: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == RETURN_MONEY);
  _auto_tr_ITEM_SELECTION_to_RETURN_MONEY_1: cover property (@(posedge clk) state_r == ITEM_SELECTION && state_next == RETURN_MONEY);
  _auto_tr_PAYMENT_VALIDATION_to_DISPENSING_ITEM: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == DISPENSING_ITEM);
  _auto_tr_PAYMENT_VALIDATION_to_RETURN_MONEY: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == RETURN_MONEY);
  _auto_tr_PAYMENT_VALIDATION_to_IDLE: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == IDLE);
  _auto_tr_DISPENSING_ITEM_to_RETURN_CHANGE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == RETURN_CHANGE);
  _auto_tr_DISPENSING_ITEM_to_IDLE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == IDLE);
  _auto_tr_RETURN_CHANGE_to_IDLE: cover property (@(posedge clk) state_r == RETURN_CHANGE && state_next == IDLE);
  _auto_tr_RETURN_MONEY_to_IDLE: cover property (@(posedge clk) state_r == RETURN_MONEY && state_next == IDLE);
  // synopsys translate_on

endmodule

