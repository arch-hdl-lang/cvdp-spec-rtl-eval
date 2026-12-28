module car_parking_system #(
  parameter int TOTAL_SPACES = 12,
  localparam int SP_W = $clog2(TOTAL_SPACES + 1)
) (
  input logic clk,
  input logic reset,
  input logic vehicle_entry_sensor,
  input logic vehicle_exit_sensor,
  output logic [SP_W-1:0] available_spaces,
  output logic [SP_W-1:0] count_car,
  output logic led_status,
  output logic [6:0] seven_seg_display_available_tens,
  output logic [6:0] seven_seg_display_available_units,
  output logic [6:0] seven_seg_display_count_tens,
  output logic [6:0] seven_seg_display_count_units
);

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    ENTRYPROCESSING = 2'd1,
    EXITPROCESSING = 2'd2,
    FULL = 2'd3
  } car_parking_system_state_t;
  
  car_parking_system_state_t state_r, state_next;
  
  logic [SP_W-1:0] avail_r;
  logic [SP_W-1:0] count_r;
  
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
      avail_r <= SP_W'(TOTAL_SPACES);
      count_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        ENTRYPROCESSING: begin
          // internal state registers
          // small helpers: digit extraction
          // 7-seg mapping: MSB = segment A, LSB = segment G (abcdefg)
          // drive outputs from registers
          // LED: 1 => available (not full), 0 => full
          // seven-seg outputs (show leading zero as '0') — decode digits using match
          // priority: handle exits first (freeing space), then entries
          // guard just in case: only decrement when space exists
          if (avail_r != 0) begin
            avail_r <= (SP_W > 1 ? SP_W : 1)'(avail_r - 1);
            count_r <= (SP_W > 1 ? SP_W : 1)'(count_r + 1);
          end
        end
        EXITPROCESSING: begin
          // guard: only decrement car count when cars present
          if (count_r != 0) begin
            avail_r <= (SP_W > 1 ? SP_W : 1)'(avail_r + 1);
            count_r <= (SP_W > 1 ? SP_W : 1)'(count_r - 1);
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (vehicle_exit_sensor && count_r != 0) state_next = EXITPROCESSING;
        else if (vehicle_entry_sensor && avail_r != 0) state_next = ENTRYPROCESSING;
        else if (vehicle_entry_sensor && avail_r == 0) state_next = FULL;
      end
      ENTRYPROCESSING: begin
        state_next = IDLE;
      end
      EXITPROCESSING: begin
        state_next = IDLE;
      end
      FULL: begin
        if (vehicle_exit_sensor && count_r != 0) state_next = EXITPROCESSING;
        else if (avail_r != 0) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    available_spaces = avail_r;
    count_car = count_r;
    led_status = avail_r != 0;
    case (avail_tens)
      0: begin
        seven_seg_display_available_tens = 7'd126;
      end
      1: begin
        seven_seg_display_available_tens = 7'd48;
      end
      2: begin
        seven_seg_display_available_tens = 7'd109;
      end
      3: begin
        seven_seg_display_available_tens = 7'd121;
      end
      4: begin
        seven_seg_display_available_tens = 7'd51;
      end
      5: begin
        seven_seg_display_available_tens = 7'd91;
      end
      6: begin
        seven_seg_display_available_tens = 7'd95;
      end
      7: begin
        seven_seg_display_available_tens = 7'd112;
      end
      8: begin
        seven_seg_display_available_tens = 7'd127;
      end
      9: begin
        seven_seg_display_available_tens = 7'd123;
      end
      default: begin
        seven_seg_display_available_tens = 7'd0;
      end
    endcase
    case (avail_units)
      0: begin
        seven_seg_display_available_units = 7'd126;
      end
      1: begin
        seven_seg_display_available_units = 7'd48;
      end
      2: begin
        seven_seg_display_available_units = 7'd109;
      end
      3: begin
        seven_seg_display_available_units = 7'd121;
      end
      4: begin
        seven_seg_display_available_units = 7'd51;
      end
      5: begin
        seven_seg_display_available_units = 7'd91;
      end
      6: begin
        seven_seg_display_available_units = 7'd95;
      end
      7: begin
        seven_seg_display_available_units = 7'd112;
      end
      8: begin
        seven_seg_display_available_units = 7'd127;
      end
      9: begin
        seven_seg_display_available_units = 7'd123;
      end
      default: begin
        seven_seg_display_available_units = 7'd0;
      end
    endcase
    case (count_tens)
      0: begin
        seven_seg_display_count_tens = 7'd126;
      end
      1: begin
        seven_seg_display_count_tens = 7'd48;
      end
      2: begin
        seven_seg_display_count_tens = 7'd109;
      end
      3: begin
        seven_seg_display_count_tens = 7'd121;
      end
      4: begin
        seven_seg_display_count_tens = 7'd51;
      end
      5: begin
        seven_seg_display_count_tens = 7'd91;
      end
      6: begin
        seven_seg_display_count_tens = 7'd95;
      end
      7: begin
        seven_seg_display_count_tens = 7'd112;
      end
      8: begin
        seven_seg_display_count_tens = 7'd127;
      end
      9: begin
        seven_seg_display_count_tens = 7'd123;
      end
      default: begin
        seven_seg_display_count_tens = 7'd0;
      end
    endcase
    case (count_units)
      0: begin
        seven_seg_display_count_units = 7'd126;
      end
      1: begin
        seven_seg_display_count_units = 7'd48;
      end
      2: begin
        seven_seg_display_count_units = 7'd109;
      end
      3: begin
        seven_seg_display_count_units = 7'd121;
      end
      4: begin
        seven_seg_display_count_units = 7'd51;
      end
      5: begin
        seven_seg_display_count_units = 7'd91;
      end
      6: begin
        seven_seg_display_count_units = 7'd95;
      end
      7: begin
        seven_seg_display_count_units = 7'd112;
      end
      8: begin
        seven_seg_display_count_units = 7'd127;
      end
      9: begin
        seven_seg_display_count_units = 7'd123;
      end
      default: begin
        seven_seg_display_count_units = 7'd0;
      end
    endcase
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
  _auto_tr_FULL_to_IDLE: cover property (@(posedge clk) state_r == FULL && state_next == IDLE);
  // synopsys translate_on

endmodule

// after an exit, if spaces are available return to Idle (or stay Full -> Idle handled by default outputs)
// deny entry while full; allow exit to be processed
// if somehow spaces become available (external change), go Idle
