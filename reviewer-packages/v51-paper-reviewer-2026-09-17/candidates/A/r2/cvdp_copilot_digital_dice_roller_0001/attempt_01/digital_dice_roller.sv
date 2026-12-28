//! ---
//! spec_md: doc/specs/digital_dice_roller.md
//! tags: [dice, fsm, counter]
//! refs:
//! ---
//!
//! Digital Dice Roller: counts 1..6 while `button` is held HIGH; latches last
//! value when released. Asynchronous active-LOW reset forces output to 0.
/// Digital Dice Roller top-level module.
///
/// Counts a 3-bit internal counter between 1 and 6 on each rising clock edge
/// while `button` is HIGH. When `button` is LOW the last value is held.
module digital_dice_roller (
  input logic clk,
  input logic reset_n,
  input logic button,
  output logic [2:0] dice_value
);

  // 1-bit button input
  // output [2:0]
  // Internal 3-bit counter with asynchronous active-low reset -> 0
  logic [2:0] counter_r;
  // On every rising edge, if button is HIGH advance the counter:
  // 0 -> 1 after reset, then 1..6 -> wrap back to 1
  // Expose current counter value as the dice output. During reset the
  // counter register holds 0, so dice_value is 0 immediately (async reset).
  assign dice_value = counter_r;
  always_ff @(posedge clk or negedge reset_n) begin
    if ((!reset_n)) begin
      counter_r <= 0;
    end else begin
      if (button) begin
        if (counter_r == 6) begin
          counter_r <= 1;
        end else begin
          counter_r <= (3 > 1 ? 3 : 1)'(counter_r + 1);
        end
      end
    end
  end

endmodule

