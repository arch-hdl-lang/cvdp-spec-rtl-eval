//! ---
//! spec_md: doc/specs/digital_dice_roller.md
//! tags: [dice, fsm, counter]
//! ---
//!
//! Digital Dice Roller: cycles a 3-bit counter 1..6 while `button` is held,
//! outputs the last shown value when `button` is released. Reset is async active-low.
/// Digital Dice Roller (module implementation).
///
/// Counter advances on each rising clock when `button` is HIGH; held when LOW.
/// Asynchronous active-low `reset_n` forces output to 0 immediately.
module digital_dice_roller (
  input logic clk,
  input logic reset_n,
  input logic button,
  output logic [2:0] dice_value
);

  // active-low asynchronous reset
  // 3-bit counter with asynchronous reset (active-low input mapped by Reset type)
  logic [2:0] counter;
  assign dice_value = counter;
  // output reflects current counter immediately (0 during reset)
  // update counter on each rising clock: advance only when button is HIGH
  always_ff @(posedge clk or negedge reset_n) begin
    if ((!reset_n)) begin
      counter <= 0;
    end else begin
      if (button) begin
        if (counter == 6) begin
          counter <= 1;
        end else begin
          counter <= (3 > 1 ? 3 : 1)'(counter + 1);
        end
      end
    end
  end

endmodule

