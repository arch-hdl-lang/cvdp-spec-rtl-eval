//! ---
//! spec_md: doc/specs/vending_machine.md
//! tags: [vending, fsm, coins]
//! refs:
//!   - "Vending machine spec cvdp_copilot_vending_machine_0001"
//! ---
//!
//! Vending machine FSM: handles item selection, coin insertion, dispensing,
//! change return, cancellation, and error handling per the provided spec.
/// Top-level vending machine FSM.
/// Implements selection, payment validation, dispense, change, and returns.
module vending_machine #(
  localparam int ACC_W = 6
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
  logic prev_coin_present;
  logic [2:0] prev_item_selected;
  logic [2:0] entry_sel_snapshot;
  logic [ACC_W-1:0] coins_accum;
  logic [2:0] selected_id;
  logic [4:0] item_price_r;
  
  logic coin_present;
  assign coin_present = coin_input != 0;
  logic coin_rising;
  assign coin_rising = coin_present && !prev_coin_present;
  logic item_button_rising;
  assign item_button_rising = item_button && !prev_item_button;
  logic cancel_rising;
  assign cancel_rising = cancel && !prev_cancel;
  logic [ACC_W-1:0] coin_input_w;
  assign coin_input_w = ACC_W'(coin_input);
  logic [ACC_W-1:0] coin_add;
  assign coin_add = coin_rising ? coin_input_w : 0;
  logic [4:0] price_for_sel;
  assign price_for_sel = item_selected == 1 ? 5 : item_selected == 2 ? 10 : item_selected == 3 ? 15 : item_selected == 4 ? 20 : 0;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= IDLE;
      prev_item_button <= 1'b0;
      prev_cancel <= 1'b0;
      prev_coin_present <= 1'b0;
      prev_item_selected <= 0;
      entry_sel_snapshot <= 0;
      coins_accum <= 0;
      selected_id <= 0;
      item_price_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Ports
          // rising-edge toggle to enter selection
          // 1..4 valid
          // coin value: 1,2,5,10 (0 means no coin)
          // rising-edge cancel
          // Parameters
          // accumulator width (covers totals up to 63)
          // Registers and helpers
          // snapshot of item_selected at entry to ITEM_SELECTION
          // latched selection
          // latched price
          // Default outputs: cleared unless a state sets them
          // State declaration and reset state
          // Helpers as lets (combinational)
          // widen coin_input for arithmetic
          // Price mapping for a given id (combinational expression)
          // Use nested ternary to avoid 'inside' or other constructs
          // IDLE: wait for item_button rising to enter selection, or detect stray coins
          // coin inserted without selection -> error and go to RETURN_MONEY
          // start selection
          // treat cancel as return path even from IDLE
          // signal will be asserted in RETURN_MONEY state
          // latch edges except item_selected (don't track selection while idle)
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          if (coin_rising) begin
            coins_accum <= coin_input_w;
          end
          // snapshot the item_selected value at the moment we enter selection
          if (item_button_rising) begin
            entry_sel_snapshot <= item_selected;
          end
        end
        ITEM_SELECTION: begin
          // ITEM_SELECTION: wait for a new selection value different from the entry snapshot; invalid IDs cause error
          // detect a new selection (must differ from the snapshot taken when entering selection)
          // valid selection: show price and proceed
          // invalid nonzero selection -> error
          // update edge detectors
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          prev_item_selected <= item_selected;
          // latch selection when it changes from the entry snapshot to a valid id
          if (item_selected != entry_sel_snapshot && item_selected >= 1 && item_selected <= 4) begin
            selected_id <= item_selected;
            item_price_r <= price_for_sel;
          end
        end
        PAYMENT_VALIDATION: begin
          // immediate cancel
          // PAYMENT_VALIDATION: accept valid coins, validate them, allow cancel
          // coin validation: allowed values 1,2,5,10
          // check for valid coin values
          // will accumulate in seq; check if enough to dispense after accumulation
          // invalid coin: error + return_money immediately, reset to IDLE
          // if already enough (in case previous coins met price) transition
          // ready to dispense
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          prev_item_selected <= item_selected;
          // handle cancel: transition will go to RETURN_MONEY and error asserted there
          if (cancel_rising) begin
          end
          // nothing else here; coins_accum preserved for RETURN_MONEY
          // handle coin input rising: accept or mark invalid
          if (coin_rising) begin
            if (coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10) begin
              coins_accum <= (ACC_W > $bits(coin_input_w) ? ACC_W : $bits(coin_input_w))'(coins_accum + coin_input_w);
            end else begin
              // invalid coin: clear accumulator (money will be returned) and keep outputs
              coins_accum <= 0;
            end
          end
        end
        DISPENSING_ITEM: begin
          // transitions
          // invalid coin: go to IDLE after signaling error and return_money (both set in comb)
          // DISPENSING_ITEM: pulse dispense_item high for one cycle, then either return change or go IDLE
          // compute change (coins_accum may include the last coin already written by seq)
          // will go to RETURN_CHANGE to emit change on next cycle
          // update edges
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          prev_item_selected <= item_selected;
        end
        RETURN_CHANGE: begin
          // RETURN_CHANGE: one-cycle change return, then reset to IDLE
          // change amount is accumulated minus price
          // clear transaction
          coins_accum <= 0;
          selected_id <= 0;
          item_price_r <= 0;
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          prev_item_selected <= item_selected;
        end
        RETURN_MONEY: begin
          // RETURN_MONEY: signal error (one cycle) and return any accumulated money, then IDLE
          // clear transaction registers
          coins_accum <= 0;
          selected_id <= 0;
          item_price_r <= 0;
          prev_item_button <= item_button;
          prev_cancel <= cancel;
          prev_coin_present <= coin_present;
          prev_item_selected <= item_selected;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (item_button_rising) state_next = ITEM_SELECTION;
        else if (coin_rising || cancel_rising) state_next = RETURN_MONEY;
      end
      ITEM_SELECTION: begin
        if (item_selected != entry_sel_snapshot && item_selected >= 1 && item_selected <= 4) state_next = PAYMENT_VALIDATION;
        else if (item_selected != entry_sel_snapshot && item_selected != 0 && !(item_selected >= 1 && item_selected <= 4)) state_next = RETURN_MONEY;
        else if (cancel_rising) state_next = RETURN_MONEY;
      end
      PAYMENT_VALIDATION: begin
        if ((ACC_W > $bits(coin_add) ? ACC_W : $bits(coin_add))'(coins_accum + coin_add) >= ACC_W'(item_price_r) && item_price_r != 0 && coin_rising) state_next = DISPENSING_ITEM;
        else if (coin_rising && !(coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10)) state_next = IDLE;
        else if (cancel_rising) state_next = RETURN_MONEY;
      end
      DISPENSING_ITEM: begin
        if (coins_accum > ACC_W'(item_price_r)) state_next = RETURN_CHANGE;
        else if (coins_accum <= ACC_W'(item_price_r)) state_next = IDLE;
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
    return_money = 1'b0;
    unique case (state_r)
      IDLE: begin
        error = 1'b0;
        if (item_button_rising) begin
        end else if (coin_rising) begin
          error = 1'b1;
        end else if (cancel_rising) begin
        end
      end
      ITEM_SELECTION: begin
        if (item_selected != entry_sel_snapshot && item_selected >= 1 && item_selected <= 4) begin
          item_price = price_for_sel;
        end else if (item_selected != entry_sel_snapshot && item_selected != 0) begin
          error = 1'b1;
        end
      end
      PAYMENT_VALIDATION: begin
        if (coin_rising) begin
          if (coin_input == 1 || coin_input == 2 || coin_input == 5 || coin_input == 10) begin
          end else begin
            error = 1'b1;
            return_money = 1'b1;
          end
        end
        if (coins_accum >= ACC_W'(item_price_r) && item_price_r != 0) begin
        end
      end
      DISPENSING_ITEM: begin
        dispense_item = 1'b1;
        dispense_item_id = selected_id;
        if (coins_accum > ACC_W'(item_price_r)) begin
        end
      end
      RETURN_CHANGE: begin
        return_change = 1'b1;
        change_amount = 5'(coins_accum - item_price_r);
      end
      RETURN_MONEY: begin
        error = 1'b1;
        return_money = coins_accum > 0;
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
  _auto_tr_PAYMENT_VALIDATION_to_IDLE: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == IDLE);
  _auto_tr_PAYMENT_VALIDATION_to_RETURN_MONEY: cover property (@(posedge clk) state_r == PAYMENT_VALIDATION && state_next == RETURN_MONEY);
  _auto_tr_DISPENSING_ITEM_to_RETURN_CHANGE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == RETURN_CHANGE);
  _auto_tr_DISPENSING_ITEM_to_IDLE: cover property (@(posedge clk) state_r == DISPENSING_ITEM && state_next == IDLE);
  _auto_tr_RETURN_CHANGE_to_IDLE: cover property (@(posedge clk) state_r == RETURN_CHANGE && state_next == IDLE);
  _auto_tr_RETURN_MONEY_to_IDLE: cover property (@(posedge clk) state_r == RETURN_MONEY && state_next == IDLE);
  // synopsys translate_on

endmodule

