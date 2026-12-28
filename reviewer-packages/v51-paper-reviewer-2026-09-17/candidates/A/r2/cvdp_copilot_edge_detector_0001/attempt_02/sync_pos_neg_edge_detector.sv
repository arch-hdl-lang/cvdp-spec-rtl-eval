//! ---
//! spec_md: doc/specs/sync_pos_neg_edge_detector.md
//! tags: [edge-detect, sync, reset]
//! ---
//!
//! Sync positive/negative edge detector: detects rising and falling edges
//! on a glitch-free, debounced input and emits one-cycle pulses on each
//! detection. Reset is asynchronous active-low (`i_rstb`).
/// Synchronous positive & negative edge detector.
///
/// Samples the input each rising i_clk; asserts the corresponding
/// output for one clock cycle when an edge is seen.
module sync_pos_neg_edge_detector (
  input logic i_clk,
  input logic i_rstb,
  input logic i_detection_signal,
  output logic o_positive_edge_detected,
  output logic o_negative_edge_detected
);

  logic rising_edge;
  logic falling_edge;
  //! Detect both rising and falling transitions on i_detection_signal.
  // Registered outputs (1-cycle observable pulses) and internal state.
  // Default asynchronous active-low reset for regs
  // Previous sampled value of the input
  logic prev;
  // Combinational edge detectors (typed wires)
  assign rising_edge = i_detection_signal && !prev;
  assign falling_edge = !i_detection_signal && prev;
  // Use the rising edge of i_clk for sampling and pulse generation.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      o_negative_edge_detected <= 1'b0;
      o_positive_edge_detected <= 1'b0;
      prev <= 1'b0;
    end else begin
      // Generate one-cycle registered pulses: assign the evaluated
      // edge conditions (which sample `prev` before it's updated) to
      // the 1-cycle output pipes. prev is then updated to the current
      // input for use in the next cycle.
      o_positive_edge_detected <= rising_edge;
      o_negative_edge_detected <= falling_edge;
      prev <= i_detection_signal;
    end
  end

endmodule

