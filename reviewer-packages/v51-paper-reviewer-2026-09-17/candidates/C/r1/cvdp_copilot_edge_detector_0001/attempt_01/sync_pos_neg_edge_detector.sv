/// sync_pos_neg_edge_detector.arch
/// Detects synchronous positive and negative edges of a debounced, glitch-free input.
/// Outputs pulse for one clock cycle when an edge is observed. Asynchronous active-low reset.
module sync_pos_neg_edge_detector (
  input logic i_clk,
  input logic i_rstb,
  input logic i_detection_signal,
  output logic o_positive_edge_detected,
  output logic o_negative_edge_detected
);

  // stored sampled history: prev_r holds the previous-sample, curr_r holds the
  // most-recent sampled value. Both are asynchronously reset by i_rstb (low).
  logic prev_r;
  logic curr_r;
  // combinational edge detection: when curr is 1 and prev was 0 it's a rising
  // edge; when curr is 0 and prev was 1 it's a falling edge. These produce
  // one-cycle pulses because prev_r <= curr_r is updated only on the clock.
  assign o_positive_edge_detected = curr_r && !prev_r;
  assign o_negative_edge_detected = prev_r && !curr_r;
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      curr_r <= 0;
      prev_r <= 0;
    end else begin
      // sample input and shift the history register
      curr_r <= i_detection_signal;
      prev_r <= curr_r;
    end
  end

endmodule

