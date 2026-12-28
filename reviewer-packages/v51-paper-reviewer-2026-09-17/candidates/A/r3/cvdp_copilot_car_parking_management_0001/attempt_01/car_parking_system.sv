//! ---
//! spec_md: doc/specs/car_parking_system.md
//! tags: [parking, fsm, display]
//! refs: []
//! ---
//!
//! Car parking management system: manages vehicle entry/exit, tracks available
//! spaces and current car count, drives LED status and two 7-segment displays
//! (tens/units) for both available spaces and car count.
/// Top-level car parking management module.
module car_parking_system #(
  parameter int TOTAL_SPACES = 12,
  localparam int OUT_W = $clog2(TOTAL_SPACES + 1),
  localparam int INT_W = 7,
  localparam [1:0] S_IDLE = 0,
  localparam [1:0] S_ENTRY = 1,
  localparam [1:0] S_EXIT = 2,
  localparam [1:0] S_FULL = 3
) (
  input logic clk,
  input logic reset,
  input logic vehicle_entry_sensor,
  input logic vehicle_exit_sensor,
  output logic [OUT_W-1:0] available_spaces,
  output logic [OUT_W-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  function automatic logic [6:0] seg_map(input logic [3:0] d);
    logic [6:0] res;
    res = d == 0 ? {1'd1, 1'd1, 1'd1, 1'd1, 1'd1, 1'd1, 1'd0} : d == 1 ? {1'd0, 1'd1, 1'd1, 1'd0, 1'd0, 1'd0, 1'd0} : d == 2 ? {1'd1, 1'd1, 1'd0, 1'd1, 1'd1, 1'd0, 1'd1} : d == 3 ? {1'd1, 1'd1, 1'd1, 1'd1, 1'd0, 1'd0, 1'd1} : d == 4 ? {1'd0, 1'd1, 1'd1, 1'd0, 1'd0, 1'd1, 1'd1} : d == 5 ? {1'd1, 1'd0, 1'd1, 1'd1, 1'd0, 1'd1, 1'd1} : d == 6 ? {1'd1, 1'd0, 1'd1, 1'd1, 1'd1, 1'd1, 1'd1} : d == 7 ? {1'd1, 1'd1, 1'd1, 1'd0, 1'd0, 1'd0, 1'd0} : d == 8 ? {1'd1, 1'd1, 1'd1, 1'd1, 1'd1, 1'd1, 1'd1} : d == 9 ? {1'd1, 1'd1, 1'd1, 1'd1, 1'd0, 1'd1, 1'd1} : {1'd0, 1'd0, 1'd0, 1'd0, 1'd0, 1'd0, 1'd0};
    seg_map = res;
  endfunction
  
  logic [3:0] avail_tens;
  logic [3:0] avail_units;
  logic [3:0] count_tens;
  logic [3:0] count_units;
  //! Parameters and intent: TOTAL_SPACES controls capacity (default 12).
  // internal width to support up to 0..99 for displays
  // Ports
  // Internal state and registers
  logic [INT_W-1:0] avail_r;
  logic [INT_W-1:0] count_r;
  logic [1:0] state_r;
  // Combinational view of outputs (no extra output-register latency)
  assign available_spaces = avail_r[OUT_W - 1:0];
  assign count_car = count_r[OUT_W - 1:0];
  assign led_status = avail_r != 0;
  // 7-seg digit extraction (decimal tens/units)
  assign avail_tens = 4'(avail_r / 10);
  assign avail_units = 4'(avail_r % 10);
  assign count_tens = 4'(count_r / 10);
  assign count_units = 4'(count_r % 10);
  // Map digits to 7-segment (MSB = A, LSB = G)
  // Drive 7-seg outputs by mapping decimal digits
  assign seven_seg_display_available_tens = seg_map(avail_tens);
  assign seven_seg_display_available_units = seg_map(avail_units);
  assign seven_seg_display_count_tens = seg_map(count_tens);
  assign seven_seg_display_count_units = seg_map(count_units);
  // Sequential FSM: synchronous updates on clk rising; async active-high reset
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      avail_r <= INT_W'(TOTAL_SPACES);
      count_r <= 0;
      state_r <= S_IDLE;
    end else begin
      if (reset) begin
        avail_r <= INT_W'(TOTAL_SPACES);
        count_r <= 0;
        state_r <= S_IDLE;
      end else if (state_r == S_IDLE) begin
        if (vehicle_entry_sensor && avail_r != 0) begin
          state_r <= S_ENTRY;
        end else if (vehicle_entry_sensor && avail_r == 0) begin
          state_r <= S_FULL;
        end else if (vehicle_exit_sensor && count_r != 0) begin
          state_r <= S_EXIT;
        end
      end else if (state_r == S_ENTRY) begin
        // Only entered when avail_r != 0
        avail_r <= (INT_W > 1 ? INT_W : 1)'(avail_r - 1);
        count_r <= (INT_W > 1 ? INT_W : 1)'(count_r + 1);
        if ((INT_W > 1 ? INT_W : 1)'(avail_r - 1) == 0) begin
          state_r <= S_FULL;
        end else begin
          state_r <= S_IDLE;
        end
      end else if (state_r == S_EXIT) begin
        // Only entered when count_r != 0
        if (count_r != 0) begin
          avail_r <= (INT_W > 1 ? INT_W : 1)'(avail_r + 1);
          count_r <= (INT_W > 1 ? INT_W : 1)'(count_r - 1);
        end
        state_r <= S_IDLE;
      end else if (state_r == S_FULL) begin
        // Deny entry while full; exit allowed
        if (vehicle_exit_sensor && count_r != 0) begin
          state_r <= S_EXIT;
        end
      end
    end
  end

endmodule

