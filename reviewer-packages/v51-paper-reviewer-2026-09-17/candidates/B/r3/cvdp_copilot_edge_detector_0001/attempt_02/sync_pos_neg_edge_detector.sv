module sync_pos_neg_edge_detector (
    input  logic i_clk,
    input  logic i_rstb,
    input  logic i_detection_signal,
    output logic o_positive_edge_detected,
    output logic o_negative_edge_detected
);

// Single-stage sample + one-cycle edge detectors
logic sync_ff;     // registered previous sample

always_ff @(posedge i_clk or negedge i_rstb) begin
    if (!i_rstb) begin
        sync_ff <= 1'b0;
        o_positive_edge_detected <= 1'b0;
        o_negative_edge_detected <= 1'b0;
    end else begin
        // capture input into first stage
        sync_ff <= i_detection_signal;
        // Use current sampled input (i_detection_signal) and previous registered value (sync_ff)
        // to detect edges occurring between the previous clock and this one. This ensures the
        // detection outputs assert for one cycle when an edge is observed.
        o_positive_edge_detected <= i_detection_signal & ~sync_ff;
        o_negative_edge_detected <= ~i_detection_signal & sync_ff;
    end
end

endmodule
