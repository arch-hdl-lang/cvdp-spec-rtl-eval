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

  //! Detect both rising and falling transitions on i_detection_signal.
  // All registers use the asynchronous active-low reset port i_rstb by default.
  // Holds the previous sampled value of i_detection_signal.
  logic prev;
  // Combinational one-cycle pulse outputs: true only when reset is inactive
  // and the appropriate edge condition is observed between the current input
  // and the stored previous sample.
  assign o_positive_edge_detected = i_rstb && i_detection_signal && !prev;
  assign o_negative_edge_detected = i_rstb && !i_detection_signal && prev;
  // Sample input at rising clock edge; prev is cleared asynchronously by i_rstb.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      prev <= 1'b0;
    end else begin
      prev <= i_detection_signal;
    end
  end

endmodule

