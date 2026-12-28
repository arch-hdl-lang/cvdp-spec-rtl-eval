/// Car Parking Management System
/// ARCH HDL implementation
// Helper: 7-segment decoder (A..G => bits [6:0]) for digits 0..9
module car_parking_system #(
  parameter int TOTAL_SPACES = 12,
  localparam int W = $clog2(TOTAL_SPACES + 1)
) (
  input logic clk,
  input logic reset,
  input logic vehicle_entry_sensor,
  input logic vehicle_exit_sensor,
  output logic [W-1:0] available_spaces,
  output logic [W-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  function automatic logic [6:0] seg7(input logic [3:0] d);
    seg7 = d == 0 ? 7'd126 : d == 1 ? 7'd48 : d == 2 ? 7'd109 : d == 3 ? 7'd121 : d == 4 ? 7'd51 : d == 5 ? 7'd91 : d == 6 ? 7'd95 : d == 7 ? 7'd112 : d == 8 ? 7'd127 : d == 9 ? 7'd123 : 7'd0;
  endfunction
  
  typedef enum logic [1:0] {
    IDLE = 2'd0,
    ENTRY_PROCESSING = 2'd1,
    EXIT_PROCESSING = 2'd2,
    FULL = 2'd3
  } car_parking_system_state_t;
  
  car_parking_system_state_t state_r, state_next;
  
  logic [W-1:0] available_r;
  logic [W-1:0] count_r;
  
  assign available_spaces = available_r;
  assign count_car = count_r;
  assign led_status = available_r != 0;
  logic [7:0] avail_ext;
  assign avail_ext = 8'($unsigned(available_r));
  logic [3:0] avail_tens;
  assign avail_tens = 4'(avail_ext / 10);
  logic [3:0] avail_units;
  assign avail_units = 4'(avail_ext % 10);
  logic [7:0] count_ext;
  assign count_ext = 8'($unsigned(count_r));
  logic [3:0] count_tens;
  assign count_tens = 4'(count_ext / 10);
  logic [3:0] count_units;
  assign count_units = 4'(count_ext % 10);
  assign seven_seg_display_available_tens = seg7(avail_tens);
  assign seven_seg_display_available_units = seg7(avail_units);
  assign seven_seg_display_count_tens = seg7(count_tens);
  assign seven_seg_display_count_units = seg7(count_units);
  logic [W-1:0] next_available_entry;
  assign next_available_entry = (W > 1 ? W : 1)'(available_r - 1);
  logic [W-1:0] next_count_entry;
  assign next_count_entry = (W > 1 ? W : 1)'(count_r + 1);
  logic [W-1:0] next_available_exit;
  assign next_available_exit = (W > 1 ? W : 1)'(available_r + 1);
  logic [W-1:0] next_count_exit;
  assign next_count_exit = (W > 1 ? W : 1)'(count_r - 1);
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      available_r <= W'(TOTAL_SPACES);
      count_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ENTRY_PROCESSING: begin
          // width to represent 0..TOTAL_SPACES
          // 7-seg outputs: MSB = segment A, LSB = segment G
          // Registers hold the current counts; async active-high reset
          // Ensure reset literal fits the declared width
          // Expose registered state as combinational outputs
          // 1 = available, 0 = full
          // Buses for decimal digit extraction (work in a wider temporary width)
          // Drive 7-seg outputs combinationally
          // Precompute next-values for entry/exit to use in seq and transitions
          // FSM states
          // Defaults for comb outputs (applied before state bodies)
          // nothing to override; outputs are let-bound to regs above
          available_r <= next_available_entry;
          count_r <= next_count_entry;
        end
        EXIT_PROCESSING: begin
          // guard against underflow/overflow by ensuring count_r > 0 when entered
          available_r <= next_available_exit;
          count_r <= next_count_exit;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (vehicle_entry_sensor && available_r != 0) state_next = ENTRY_PROCESSING;
        else if (vehicle_entry_sensor && available_r == 0) state_next = FULL;
        else if (vehicle_exit_sensor && count_r != 0) state_next = EXIT_PROCESSING;
      end
      ENTRY_PROCESSING: begin
        if (next_available_entry == 0) state_next = FULL;
        else state_next = IDLE;
      end
      EXIT_PROCESSING: begin
        state_next = IDLE;
      end
      FULL: begin
        if (vehicle_exit_sensor && count_r != 0) state_next = EXIT_PROCESSING;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      ENTRY_PROCESSING: begin
      end
      EXIT_PROCESSING: begin
      end
      FULL: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_Idle: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_Entry_Processing: cover property (@(posedge clk) state_r == ENTRY_PROCESSING);
  _auto_reach_Exit_Processing: cover property (@(posedge clk) state_r == EXIT_PROCESSING);
  _auto_reach_Full: cover property (@(posedge clk) state_r == FULL);
  _auto_tr_IDLE_to_ENTRY_PROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == ENTRY_PROCESSING);
  _auto_tr_IDLE_to_FULL: cover property (@(posedge clk) state_r == IDLE && state_next == FULL);
  _auto_tr_IDLE_to_EXIT_PROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == EXIT_PROCESSING);
  _auto_tr_ENTRY_PROCESSING_to_FULL: cover property (@(posedge clk) state_r == ENTRY_PROCESSING && state_next == FULL);
  _auto_tr_ENTRY_PROCESSING_to_IDLE: cover property (@(posedge clk) state_r == ENTRY_PROCESSING && state_next == IDLE);
  _auto_tr_EXIT_PROCESSING_to_IDLE: cover property (@(posedge clk) state_r == EXIT_PROCESSING && state_next == IDLE);
  _auto_tr_FULL_to_EXIT_PROCESSING: cover property (@(posedge clk) state_r == FULL && state_next == EXIT_PROCESSING);
  // synopsys translate_on

endmodule

// otherwise remain in Full and deny entry
