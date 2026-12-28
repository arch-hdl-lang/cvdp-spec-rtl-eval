/// Car Parking Management System
/// Manages vehicle entry/exit, tracks available spaces and car count,
/// exposes LED and 7-seg display outputs (2-digit) with MSB segment=A ... LSB=G.
// Helper: 7-seg mapping (MSB = A, LSB = G)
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
    if (d == 0) begin
      return 7'd126;
    end else if (d == 1) begin
      return 7'd48;
    end else begin
      if (d == 2) begin
        return 7'd109;
      end else if (d == 3) begin
        return 7'd121;
      end else begin
        if (d == 4) begin
          return 7'd51;
        end else if (d == 5) begin
          return 7'd91;
        end else begin
          if (d == 6) begin
            return 7'd95;
          end else if (d == 7) begin
            return 7'd112;
          end else begin
            if (d == 8) begin
              return 7'd127;
            end else if (d == 9) begin
              return 7'd123;
            end
          end
        end
      end
    end
    return 7'd0;
  endfunction
  
  typedef enum logic [1:0] {
    IDLE = 2'd0,
    ENTRYPROCESSING = 2'd1,
    EXITPROCESSING = 2'd2,
    FULL = 2'd3
  } car_parking_system_state_t;
  
  car_parking_system_state_t state_r, state_next;
  
  logic [W-1:0] avail_r;
  logic [W-1:0] count_r;
  
  logic [3:0] avail_tens;
  assign avail_tens = 4'(avail_r / 10);
  logic [3:0] avail_units;
  assign avail_units = 4'(avail_r % 10);
  logic [3:0] count_tens;
  assign count_tens = 4'(count_r / 10);
  logic [3:0] count_units;
  assign count_units = 4'(count_r % 10);
  
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state_r <= IDLE;
      avail_r <= W'(TOTAL_SPACES);
      count_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ENTRYPROCESSING: begin
          // Parameters
          // Ports
          // Internal state registers
          // Digit breakup helpers (let bindings at FSM scope)
          // Helper: 7-seg mapping (MSB = A, LSB = G)
          // Expose registered counts on outputs (combinational view of regs)
          // compute digits for available spaces and car count (lets declared at FSM scope)
          // Prioritize exit to free space, then entry. If entry and no space -> Full.
          // perform entry: decrement available, increment count
          avail_r <= (W > 1 ? W : 1)'(avail_r - 1);
          count_r <= (W > 1 ? W : 1)'(count_r + 1);
        end
        EXITPROCESSING: begin
          // return to idle after processing
          // perform exit: increment available, decrement count (guarded by Idle check)
          avail_r <= (W > 1 ? W : 1)'(avail_r + 1);
          count_r <= (W > 1 ? W : 1)'(count_r - 1);
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (vehicle_exit_sensor && count_r > 0) state_next = EXITPROCESSING;
        else if (vehicle_entry_sensor && avail_r > 0) state_next = ENTRYPROCESSING;
        else if (vehicle_entry_sensor && avail_r == 0) state_next = FULL;
      end
      ENTRYPROCESSING: begin
        state_next = IDLE;
      end
      EXITPROCESSING: begin
        state_next = IDLE;
      end
      FULL: begin
        if (vehicle_exit_sensor && count_r > 0) state_next = EXITPROCESSING;
        else if (vehicle_entry_sensor) state_next = FULL;
        else if (!vehicle_entry_sensor && !vehicle_exit_sensor) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    available_spaces = avail_r;
    count_car = count_r;
    led_status = avail_r > 0;
    seven_seg_display_available_tens = seg7(avail_tens);
    seven_seg_display_available_units = seg7(avail_units);
    seven_seg_display_count_tens = seg7(count_tens);
    seven_seg_display_count_units = seg7(count_units);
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
  _auto_tr_IDLE_to_EXITPROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == EXITPROCESSING);
  _auto_tr_IDLE_to_ENTRYPROCESSING: cover property (@(posedge clk) state_r == IDLE && state_next == ENTRYPROCESSING);
  _auto_tr_IDLE_to_FULL: cover property (@(posedge clk) state_r == IDLE && state_next == FULL);
  _auto_tr_ENTRYPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == ENTRYPROCESSING && state_next == IDLE);
  _auto_tr_EXITPROCESSING_to_IDLE: cover property (@(posedge clk) state_r == EXITPROCESSING && state_next == IDLE);
  _auto_tr_FULL_to_EXITPROCESSING: cover property (@(posedge clk) state_r == FULL && state_next == EXITPROCESSING);
  _auto_tr_FULL_to_FULL: cover property (@(posedge clk) state_r == FULL && state_next == FULL);
  _auto_tr_FULL_to_IDLE: cover property (@(posedge clk) state_r == FULL && state_next == IDLE);
  // synopsys translate_on

endmodule

// led_status already driven by default as (avail_r > 0) -> false here
// deny entry: no state change on entry sensor
// stay while entry attempts continue
