// Single-file implementation of sync_pos_neg_edge_detector (Verilog-2001 compatible)
module sync_pos_neg_edge_detector (
  input  i_clk,
  input  i_rstb, // async active-low reset
  input  i_detection_signal,
  output reg o_positive_edge_detected,
  output reg o_negative_edge_detected
);

  // Previous sampled value of the input
  reg prev_sample;

  // Sequential logic: sample input and generate one-cycle pulses
  always @(posedge i_clk or negedge i_rstb) begin
    if (!i_rstb) begin
      prev_sample               <= 1'b0;
      o_positive_edge_detected  <= 1'b0;
      o_negative_edge_detected  <= 1'b0;
    end else begin
      // Detect edges using current input and previous sampled value.
      o_positive_edge_detected <= (i_detection_signal & ~prev_sample);
      o_negative_edge_detected <= (~i_detection_signal & prev_sample);

      // Update previous sample
      prev_sample <= i_detection_signal;
    end
  end

endmodule
