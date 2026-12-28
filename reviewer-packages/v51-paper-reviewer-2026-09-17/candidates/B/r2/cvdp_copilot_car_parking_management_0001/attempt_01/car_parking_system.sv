// Car Parking Management System
module car_parking_system #(
  parameter int TOTAL_SPACES = 12
)(
  input  logic clk,
  input  logic reset,
  input  logic vehicle_entry_sensor,
  input  logic vehicle_exit_sensor,
  output logic [$clog2(TOTAL_SPACES+1)-1:0] available_spaces,
  output logic [$clog2(TOTAL_SPACES+1)-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  // Width for internal counters
  localparam int W = $clog2(TOTAL_SPACES+1);

  // FSM states
  typedef enum logic [1:0] {S_IDLE=2'b00, S_ENTRY=2'b01, S_EXIT=2'b10, S_FULL=2'b11} state_t;
  state_t state;

  // Sensor edge detect
  logic entry_d, exit_d;
  logic entry_event, exit_event;

  // Internal regs (use integer width internally to avoid mixed-width warnings)
  int avail_r;
  int count_r;
  localparam int TOTAL_SPACES_I = TOTAL_SPACES;

  // Edge detection and synchronous state update
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      entry_d <= 1'b0;
      exit_d <= 1'b0;
    end else begin
      entry_d <= vehicle_entry_sensor;
      exit_d <= vehicle_exit_sensor;
      // capture sensor history only; FSM and counters updated elsewhere
    end
  end

  assign entry_event = vehicle_entry_sensor & ~entry_d;
  assign exit_event  = vehicle_exit_sensor  & ~exit_d;

  // Sequential FSM and counters
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      state <= S_IDLE;
      avail_r <= TOTAL_SPACES_I;
      count_r <= 0;
    end else begin
      // default: hold state
      state <= state;
      // process events depending on state
      case (state)
        S_IDLE: begin
      if (entry_event) begin
            if (count_r < TOTAL_SPACES_I) begin
              // process entry
              count_r <= count_r + 1;
              avail_r <= avail_r - 1;
              // move to ENTRY transient state; if now full go to FULL
              if (count_r + 1 == TOTAL_SPACES_I)
                state <= S_FULL;
              else
                state <= S_ENTRY;
            end else begin
              state <= S_FULL;
            end
          end else if (exit_event) begin
            if (count_r > 0) begin
              count_r <= count_r - 1;
              avail_r <= avail_r + 1;
              state <= S_EXIT;
            end else begin
              state <= S_IDLE;
            end
          end else begin
            state <= S_IDLE;
          end
        end

        S_ENTRY: begin
          // transient: return to idle unless full
          if (count_r == TOTAL_SPACES_I)
            state <= S_FULL;
          else
            state <= S_IDLE;
        end

        S_EXIT: begin
          state <= S_IDLE;
        end

        S_FULL: begin
          // in full, deny entries; allow exits
          if (exit_event && count_r > 0) begin
            count_r <= count_r - 1;
            avail_r <= avail_r + 1;
            state <= S_EXIT;
          end else begin
            state <= S_FULL;
          end
        end

        default: state <= S_IDLE;
      endcase
    end
  end

  // Output assignments
  // truncate internal ints to output widths
  assign available_spaces = avail_r[W-1:0];
  assign count_car = count_r[W-1:0];
  assign led_status = (avail_r > 0) ? 1'b1 : 1'b0;

  // 7-seg decoder function: bits [6:0] = {A,B,C,D,E,F,G} with MSB A, LSB G
  function automatic logic [6:0] digit7seg(input int digit);
    case (digit)
      0: digit7seg = 7'b1111110; // 0
      1: digit7seg = 7'b0110000; // 1
      2: digit7seg = 7'b1101101; // 2
      3: digit7seg = 7'b1111001; // 3
      4: digit7seg = 7'b0110011; // 4
      5: digit7seg = 7'b1011011; // 5
      6: digit7seg = 7'b1011111; // 6
      7: digit7seg = 7'b1110000; // 7
      8: digit7seg = 7'b1111111; // 8
      9: digit7seg = 7'b1111011; // 9
      default: digit7seg = 7'b0000000; // blank
    endcase
  endfunction

  // Break numbers into tens and units for display (0-99)
  logic [6:0] avail_tens, avail_units, count_tens, count_units;
  always_comb begin
    int avail_int;
    int count_int;
    avail_int = avail_r;
    count_int = count_r;
    avail_tens = digit7seg((avail_int / 10) % 10);
    avail_units = digit7seg(avail_int % 10);
    count_tens = digit7seg((count_int / 10) % 10);
    count_units = digit7seg(count_int % 10);
  end

  assign seven_seg_display_available_tens  = avail_tens;
  assign seven_seg_display_available_units = avail_units;
  assign seven_seg_display_count_tens      = count_tens;
  assign seven_seg_display_count_units     = count_units;

endmodule
