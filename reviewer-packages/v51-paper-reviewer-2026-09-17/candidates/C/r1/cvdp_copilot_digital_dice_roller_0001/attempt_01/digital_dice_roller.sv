/// Digital Dice Roller
/// - FSM with IDLE and ROLLING states
/// - async active-low reset (reset_n) forces dice_value = 0 immediately
/// - while button is HIGH on clock edges, counter advances 0->1 then 1..6->1
/// - when button LOW, hold last value
module digital_dice_roller (
  input logic clk,
  input logic reset_n,
  input logic button,
  output logic [2:0] dice_value
);

  typedef enum logic [0:0] {
    IDLE = 1'd0,
    ROLLING = 1'd1
  } digital_dice_roller_state_t;
  
  digital_dice_roller_state_t state_r, state_next;
  
  logic [2:0] counter_r;
  
  assign dice_value = counter_r;
  
  always_ff @(posedge clk or negedge reset_n) begin
    if ((!reset_n)) begin
      state_r <= IDLE;
      counter_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // internal 3-bit counter storing displayed value; reset -> 0
          // FSM states
          // Output reflects the stored counter (combinationally)
          if (button) begin
            if (counter_r == 6) begin
              counter_r <= 1;
            end else begin
              counter_r <= (3 > 1 ? 3 : 1)'(counter_r + 1);
            end
          end
        end
        ROLLING: begin
          if (button) begin
            if (counter_r == 6) begin
              counter_r <= 1;
            end else begin
              counter_r <= (3 > 1 ? 3 : 1)'(counter_r + 1);
            end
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
        if (button) state_next = ROLLING;
      end
      ROLLING: begin
        if (!button) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      ROLLING: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_ROLLING: cover property (@(posedge clk) state_r == ROLLING);
  _auto_tr_IDLE_to_ROLLING: cover property (@(posedge clk) state_r == IDLE && state_next == ROLLING);
  _auto_tr_ROLLING_to_IDLE: cover property (@(posedge clk) state_r == ROLLING && state_next == IDLE);
  // synopsys translate_on

endmodule

