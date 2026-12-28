//! ---
//! spec_md: doc/specs/digital_dice_roller.md
//! tags: [dice, fsm, counter]
//! ---
//!
//! Digital Dice Roller: cycles through values 1..6 while `button` is HIGH; holds the last
//! shown value when `button` is LOW. Asynchronous active-low reset forces output to 0.
/// Digital Dice Roller top-level module.
///
/// FSM-like behavior between IDLE and ROLLING is implemented; counter updates occur on every
/// rising clock edge when `button` is high. Use `rolling` as an internal state flag.
module digital_dice_roller (
  input logic clk,
  input logic reset_n,
  input logic button,
  output logic [2:0] dice_value
);

  //! Transition table (current, input) -> next / outputs
  //! - IDLE, button==1 -> ROLLING, counter increments on clock edges
  //! - ROLLING, button==0 -> IDLE, hold counter
  //! Counter range: 0 (reset) -> 1..6 during rolling; wraps 6->1
  // Registers
  logic [2:0] counter_r;
  // holds 0..6 (3 bits)
  logic rolling;
  // state flag: true while button was high at last clock
  // Combinational output mirrors counter (0 indicates reset state)
  assign dice_value = counter_r;
  // Synchronous datapath: sample `button` at the rising edge and update counter accordingly.
  // This ensures that a HIGH button sampled at a clock edge advances the counter on that same edge
  // (no entry-state latency).
  always_ff @(posedge clk or negedge reset_n) begin
    if ((!reset_n)) begin
      counter_r <= 0;
      rolling <= 1'b0;
    end else begin
      if (button) begin
        // Advance 0->1 on first press; cycle 1..6
        counter_r <= counter_r == 6 ? 1 : (3 > 1 ? 3 : 1)'(counter_r + 1);
      end
      // Update rolling flag to reflect button sampled at the edge (keeps an FSM-like state)
      rolling <= button;
    end
  end

endmodule

