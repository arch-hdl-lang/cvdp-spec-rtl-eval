//! ---
//! spec_md: doc/specs/car_parking_system.md
//! tags: [parking, fsm, display, seven_seg]
//! ---
//!
//! Car Parking Management System: FSM-driven parking manager that tracks available
//! spaces and cars, drives LED status and two 2-digit 7-segment displays (tens/units)
//! for both available spaces and car count. MSB of each 7-bit segment vector is
//! segment A, LSB is segment G.
/// Top-level car parking management system implemented as an FSM module.
// 7-segment decoder: bit6..bit0 => A B C D E F G (MSB A)
module car_parking_system #(
  parameter int TOTAL_SPACES = 12,
  localparam int CNT_W = $clog2(TOTAL_SPACES + 1)
) (
  input logic clk,
  input logic reset,
  input logic vehicle_entry_sensor,
  input logic vehicle_exit_sensor,
  output logic [CNT_W-1:0] available_spaces,
  output logic [CNT_W-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  function automatic logic [6:0] seg7(input logic [3:0] d);
    if (d == 0) begin
      seg7 = 'b1111110;
    end else if (d == 1) begin
      seg7 = 'b110000;
    end else begin
      if (d == 2) begin
        seg7 = 'b1101101;
      end else if (d == 3) begin
        seg7 = 'b1111001;
      end else begin
        if (d == 4) begin
          seg7 = 'b110011;
        end else if (d == 5) begin
          seg7 = 'b1011011;
        end else begin
          if (d == 6) begin
            seg7 = 'b1011111;
          end else if (d == 7) begin
            seg7 = 'b1110000;
          end else begin
            if (d == 8) begin
              seg7 = 'b1111111;
            end else if (d == 9) begin
              seg7 = 'b1111011;
            end else begin
              seg7 = 'b0;
            end
          end
        end
      end
    end
  endfunction
  
  typedef enum logic [1:0] {
    IDLE = 2'd0,
    ENTRYPROCESSING = 2'd1,
    EXITPROCESSING = 2'd2,
    FULL = 2'd3
  } car_parking_system_state_t;
  
  car_parking_system_state_t state_r, state_next;
  
  logic [CNT_W-1:0] available_spaces_r;
  logic [CNT_W-1:0] count_car_r;
  
  assign available_spaces = available_spaces_r;
  assign count_car = count_car_r;
  assign led_status = available_spaces_r != 0;
  logic [3:0] avail_tens;
  assign avail_tens = available_spaces_r / 10;
  logic [3:0] avail_units;
  assign avail_units = available_spaces_r % 10;
  logic [3:0] count_tens;
  assign count_tens = count_car_r / 10;
  logic [3:0] count_units;
  assign count_units = count_car_r % 10;
  assign seven_seg_display_available_tens = seg7(avail_tens);
  assign seven_seg_display_available_units = seg7(avail_units);
  assign seven_seg_display_count_tens = seg7(count_tens);
  assign seven_seg_display_count_units = seg7(count_units);
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      available_spaces_r <= CNT_W'(TOTAL_SPACES);
      count_car_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ENTRYPROCESSING: begin
          // active-high asynchronous reset
          // 1 = available, 0 = full
          // 7-seg outputs: MSB = segment A, LSB = segment G
          //! Module intent: simple parking lot FSM with Idle, Entry, Exit, Full states.
          // Registers for counts with asynchronous reset
          // Combinational outputs reflect registers
          // Small helper: split a 0..99 value into tens and units (both UInt<4>)
          // Drive 7-seg outputs from decoded digits
          // FSM states
          // default no pending operations
          // detect request conditions
          // transitions
          available_spaces_r <= CNT_W'((CNT_W > 1 ? CNT_W : 1)'(available_spaces_r - 1));
          count_car_r <= CNT_W'((CNT_W > 1 ? CNT_W : 1)'(count_car_r + 1));
        end
        EXITPROCESSING: begin
          available_spaces_r <= CNT_W'((CNT_W > 1 ? CNT_W : 1)'(available_spaces_r + 1));
          count_car_r <= CNT_W'((CNT_W > 1 ? CNT_W : 1)'(count_car_r - 1));
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (vehicle_entry_sensor && available_spaces_r != 0) state_next = ENTRYPROCESSING;
        else if (vehicle_exit_sensor && count_car_r != 0) state_next = EXITPROCESSING;
        else if (vehicle_entry_sensor && available_spaces_r == 0) state_next = FULL;
      end
      ENTRYPROCESSING: begin
        state_next = IDLE;
      end
      EXITPROCESSING: begin
        state_next = IDLE;
      end
      FULL: begin
        if (vehicle_exit_sensor && count_car_r != 0) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      ENTRYPROCESSING: begin
      end
      EXITPROCESSING: begin
      end
      FULL: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_Idle: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_EntryProcessing: cover property (@(posedge clk) state_r == ENTRYPROCESSING);
  _auto_reach_ExitProcessing: cover property (@(posedge clk) state_r == EXITPROCESSING);
  _auto_reach_Full: cover property (@(posedge clk) state_r == FULL);
  _auto_tr_IDLE_to_ENTRYPROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == ENTRYPROCESSING);
  _auto_tr_IDLE_to_EXITPROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == EXITPROCESSING);
  _auto_tr_IDLE_to_FULL: cover property (@(posedge clk) state_r == IDLE && state_next == FULL);
  _auto_tr_ENTRYPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == ENTRYPROCESSING && state_next == IDLE);
  _auto_tr_EXITPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == EXITPROCESSING && state_next == IDLE);
  _auto_tr_FULL_to_IDLE: cover property (@(posedge clk) state_r == FULL && state_next == IDLE);
  // synopsys translate_on

endmodule

// LED driven by available_spaces_r; stay in Full until an exit occurs
