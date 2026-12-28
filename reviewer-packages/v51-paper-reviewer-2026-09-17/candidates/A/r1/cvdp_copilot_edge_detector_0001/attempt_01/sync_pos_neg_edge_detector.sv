//! ---
//! spec_md: doc/specs/sync_pos_neg_edge_detector.md
//! tags: [edge-detection, sync, reset]
//! refs: []
//! ---
//!
//! Synchronous positive and negative edge detector for a glitch-free, debounced input.
/// Detects rising and falling edges of i_detection_signal and emits one-cycle pulses.
module sync_pos_neg_edge_detector (
  input logic i_clk,
  input logic i_rstb,
  input logic i_detection_signal,
  output logic o_positive_edge_detected,
  output logic o_negative_edge_detected
);

  //! Simple synchronous edge detector. Uses a 1-flop history to detect edges
  //! and produces one-cycle synchronous pulses on detection. Asynchronous active-low reset.
  // One-bit history register to hold previous sampled value of the input
  logic prev_sample;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      prev_sample <= 0;
    end else begin
      // Detect rising edge: current input high and previous sample low
      // Detect falling edge: current input low and previous sample high
      // Update history
      prev_sample <= i_detection_signal;
    end
  end
  always_ff @(posedge i_clk) begin
    if (i_detection_signal && !prev_sample) begin
      o_positive_edge_detected <= 1;
    end else begin
      o_positive_edge_detected <= 0;
    end
    if (!i_detection_signal && prev_sample) begin
      o_negative_edge_detected <= 1;
    end else begin
      o_negative_edge_detected <= 0;
    end
  end

endmodule

