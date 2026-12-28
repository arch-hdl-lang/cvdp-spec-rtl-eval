module sync_pos_neg_edge_detector (
    input  logic i_clk,
    input  logic i_rstb,
    input  logic i_detection_signal,
    output logic o_positive_edge_detected,
    output logic o_negative_edge_detected
);

// Two-stage synchronizer + one-cycle edge detectors
logic sync_ff;     // first-stage registered input
logic sync_ff_d;   // delayed copy for edge detection

always_ff @(posedge i_clk or negedge i_rstb) begin
    if (!i_rstb) begin
        sync_ff <= 1'b0;
        sync_ff_d <= 1'b0;
        o_positive_edge_detected <= 1'b0;
        o_negative_edge_detected <= 1'b0;
    end else begin
        sync_ff <= i_detection_signal;
        sync_ff_d <= sync_ff;

        // Assert for one clock cycle when a transition is observed
        o_positive_edge_detected <= sync_ff & ~sync_ff_d;
        o_negative_edge_detected <= ~sync_ff & sync_ff_d;
    end
end

endmodule
