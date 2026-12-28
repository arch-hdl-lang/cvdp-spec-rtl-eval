/// Digital Dice Roller
/// 3-bit dice_value output, cycles 1..6 while button is pressed.
/// Asynchronous active-low reset `reset_n` forces dice_value to 0 immediately.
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
  
  always_ff @(posedge clk or negedge reset_n) begin
    if ((!reset_n)) begin
      state_r <= IDLE;
      counter_r <= 0;
    end else begin
      state_r <= state_next;
      // Stored counter (0 on reset, 1..6 while rolling)
      // Default behaviors applied in every state: drive output and update counter on clock
      // output follows the stored counter (0 during reset, 1..6 after rolling)
      if (button) begin
        // Advance: 0 -> 1 after reset, then 1->2->...->6->1
        if (counter_r == 6) begin
          counter_r <= 1;
        end else begin
          counter_r <= (3 > 1 ? 3 : 1)'(counter_r + 1);
        end
      end
      unique case (state_r)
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
    dice_value = counter_r;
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

// FSM states
