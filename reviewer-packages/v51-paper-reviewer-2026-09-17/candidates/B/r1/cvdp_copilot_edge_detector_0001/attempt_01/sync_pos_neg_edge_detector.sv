// sync_pos_neg_edge_detector.sv
// Detect positive and negative edges on a debounced, glitch-free input.
module sync_pos_neg_edge_detector (
    input  wire i_clk,
    input  wire i_rstb,               // asynchronous active-low reset
    input  wire i_detection_signal,
    output reg  o_positive_edge_detected,
    output reg  o_negative_edge_detected
);

    // previous sampled value of the detection signal
    reg prev_detection;

    // Asynchronous active-low reset; edge detection pulses are one cycle wide.
    always @(posedge i_clk or negedge i_rstb) begin
        if (!i_rstb) begin
            prev_detection            <= 1'b0;
            o_positive_edge_detected  <= 1'b0;
            o_negative_edge_detected  <= 1'b0;
        end else begin
            // detect edges relative to the previous sampled value
            o_positive_edge_detected <= (i_detection_signal & ~prev_detection);
            o_negative_edge_detected <= (~i_detection_signal & prev_detection);

            // update stored sample
            prev_detection <= i_detection_signal;
        end
    end

endmodule
