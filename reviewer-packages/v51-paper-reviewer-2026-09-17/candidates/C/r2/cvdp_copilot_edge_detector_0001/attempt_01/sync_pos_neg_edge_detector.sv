/// sync_pos_neg_edge_detector.arch
///
/// Synchronous positive and negative edge detector.
/// Samples a glitch-free, debounced input and emits one-cycle
/// pulses for rising and falling edges. Asynchronous active-low reset
/// clears internal state and outputs.
module sync_pos_neg_edge_detector (
  input logic i_clk,
  input logic i_rstb,
  input logic i_detection_signal,
  output logic o_positive_edge_detected,
  output logic o_negative_edge_detected
);

  // active-low async reset
  // one-cycle pulse on rising edge
  // one-cycle pulse on falling edge
  // Stored sample of the input and its previous value. Both cleared by async reset.
  logic prev_r;
  logic curr_r;
  // Combinational outputs derived from the sampled registers. When a transition
  // occurs (curr_r != prev_r) the corresponding output is asserted for one
  // clock cycle (visible after the registers update on the clock edge).
  assign o_positive_edge_detected = curr_r && !prev_r;
  assign o_negative_edge_detected = !curr_r && prev_r;
  // Sample the input on the rising clock edge. prev_r follows the prior
  // sampled value so the comb above detects edges for exactly one cycle.
  always_ff @(posedge i_clk or negedge i_rstb) begin
    if ((!i_rstb)) begin
      curr_r <= 0;
      prev_r <= 0;
    end else begin
      prev_r <= curr_r;
      curr_r <= i_detection_signal;
    end
  end

endmodule

