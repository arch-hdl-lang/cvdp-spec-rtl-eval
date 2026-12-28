//! ---
//! spec_md: doc/specs/car_parking_system.md
//! tags: [parking, fsm, display, seven_seg]
//! ---
//!
//! Car Parking Management System: FSM-driven parking manager that tracks available spaces and cars,
//! drives an availability LED and two 2-digit 7-segment displays (tens+units) for available spaces
//! and current car count. Seven-seg bit ordering: MSB=A .. LSB=G.
/// 7-segment mapper: top-level pure function used by the FSM below.
// 0: 0b1111110
// 1: 0b0110000
// 2: 0b1101101
// 3: 0b1111001
// 4: 0b0110011
// 5: 0b1011011
// 6: 0b1011111
// 7: 0b1110000
// 8: 0b1111111
// 9: 0b1111011
/// Top-level FSM for the car parking management system.
/// Manages entry/exit, counts, LED status, and 7-segment digit encoding.
module car_parking_system #(
  parameter int TOTAL_SPACES = 12,
  localparam int COUNT_W = $clog2(TOTAL_SPACES + 1)
) (
  input logic clk,
  input logic reset,
  input logic vehicle_entry_sensor,
  input logic vehicle_exit_sensor,
  output logic [COUNT_W-1:0] available_spaces,
  output logic [COUNT_W-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  function automatic logic [6:0] seg7(input logic [3:0] d);
    if (d == 0) begin
      seg7 = 7'd126;
    end else if (d == 1) begin
      seg7 = 7'd48;
    end else begin
      if (d == 2) begin
        seg7 = 7'd109;
      end else if (d == 3) begin
        seg7 = 7'd121;
      end else begin
        if (d == 4) begin
          seg7 = 7'd51;
        end else if (d == 5) begin
          seg7 = 7'd91;
        end else begin
          if (d == 6) begin
            seg7 = 7'd95;
          end else if (d == 7) begin
            seg7 = 7'd112;
          end else begin
            if (d == 8) begin
              seg7 = 7'd127;
            end else if (d == 9) begin
              seg7 = 7'd123;
            end else begin
              seg7 = 7'd0;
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
  
  logic [COUNT_W-1:0] avail_r;
  logic [COUNT_W-1:0] count_r;
  
  logic [COUNT_W-1:0] avail_val;
  assign avail_val = avail_r;
  logic [COUNT_W-1:0] count_val;
  assign count_val = count_r;
  logic [3:0] avail_tens;
  assign avail_tens = avail_val / 10;
  logic [3:0] avail_units;
  assign avail_units = avail_val % 10;
  logic [3:0] count_tens;
  assign count_tens = count_val / 10;
  logic [3:0] count_units;
  assign count_units = count_val % 10;
  assign seven_seg_display_available_tens = seg7(avail_tens);
  assign seven_seg_display_available_units = seg7(avail_units);
  assign seven_seg_display_count_tens = seg7(count_tens);
  assign seven_seg_display_count_units = seg7(count_units);
  assign available_spaces = avail_r;
  assign count_car = count_r;
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      avail_r <= COUNT_W'(TOTAL_SPACES);
      count_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ENTRYPROCESSING: begin
          // expose counts combinationally (reflect internal registers)
          /// Internal state: number of free spaces and number of cars present.
          // combinational views and display encodings (scope-level lets)
          // expose register values as combinational outputs
          // default combinational outputs (overridden per-state as needed)
          // transitions: entry -> process or full; exit -> process
          // One-clock processing: update counters on clock edge then return to Idle
          avail_r <= (COUNT_W > 1 ? COUNT_W : 1)'(avail_r - 1);
          count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1);
        end
        EXITPROCESSING: begin
          // avoid underflow by relying on transition guards
          avail_r <= (COUNT_W > 1 ? COUNT_W : 1)'(avail_r + 1);
          count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r - 1);
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (vehicle_entry_sensor && avail_r != 0) state_next = ENTRYPROCESSING;
        else if (vehicle_entry_sensor && avail_r == 0) state_next = FULL;
        else if (vehicle_exit_sensor && count_r != 0) state_next = EXITPROCESSING;
      end
      ENTRYPROCESSING: begin
        state_next = IDLE;
      end
      EXITPROCESSING: begin
        state_next = IDLE;
      end
      FULL: begin
        if (vehicle_exit_sensor && count_r != 0) state_next = EXITPROCESSING;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    led_status = avail_r != 0;
    unique case (state_r)
      IDLE: begin
      end
      ENTRYPROCESSING: begin
      end
      EXITPROCESSING: begin
      end
      FULL: begin
        // in Full state LED indicates full (0 = full per spec)
        led_status = 1'b0;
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
  _auto_tr_IDLE_to_FULL: cover property (@(posedge clk) state_r == IDLE && state_next == FULL);
  _auto_tr_IDLE_to_EXITPROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == EXITPROCESSING);
  _auto_tr_ENTRYPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == ENTRYPROCESSING && state_next == IDLE);
  _auto_tr_EXITPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == EXITPROCESSING && state_next == IDLE);
  _auto_tr_FULL_to_EXITPROCESSING: cover property (@(posedge clk) state_r == FULL && state_next == EXITPROCESSING);
  // synopsys translate_on

endmodule

// allow exit processing from full if a car leaves
