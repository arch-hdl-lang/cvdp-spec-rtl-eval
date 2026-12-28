//! ---
//! spec_md: doc/specs/sync_pos_neg_edge_detector.md
//! tags: [edge_detection, sync, reset]
//! ---
//!
//! Synchronous positive/negative edge detector for a debounced, glitch-free input.
/// Detects rising and falling edges on a sampled input and emits one-cycle pulses.
module sync_pos_neg_edge_detector (
  input logic i_clk,
  input logic i_rstb,
  input logic i_detection_signal,
  output logic o_positive_edge_detected,
  output logic o_negative_edge_detected
);

  //! Synchronous edge detector. Samples the input on i_clk rising and
  //! asserts a single-cycle pulse on the respective output when a rising
  //! or falling transition is observed. Asynchronous active-low reset clears
  //! internal state and outputs.
  // Registers hold the current and previous sampled input values.
  logic sig_r;
  logic prev_r;
  // Default clock for seq blocks in this module.
  // Sample input and rotate previous value.
  // Combinational outputs: asserted for one clock cycle when transition observed.
  assign o_positive_edge_detected = sig_r && !prev_r;
  assign o_negative_edge_detected = !sig_r && prev_r;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      prev_r <= 0;
      sig_r <= 0;
    end else begin
      prev_r <= sig_r;
      sig_r <= i_detection_signal;
    end
  end

endmodule

