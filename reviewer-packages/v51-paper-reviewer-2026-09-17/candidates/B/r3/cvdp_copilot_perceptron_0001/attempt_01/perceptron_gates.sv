// gate_target placed after top module to match filename/module convention

module perceptron_gates(
    input  logic clk,
    input  logic rst_n,
    input  logic signed [3:0] x1,
    input  logic signed [3:0] x2,
    input  logic learning_rate,
    input  logic signed [3:0] threshold,
    input  logic [1:0] gate_select,

    output logic signed [3:0] percep_w1,
    output logic signed [3:0] percep_w2,
    output logic signed [3:0] percep_bias,
    output logic [3:0] present_addr,
    output logic stop,
    output logic [2:0] input_index,
    output logic signed [3:0] y_in,
    output logic signed [3:0] y,
    output logic signed [3:0] prev_percep_wt_1,
    output logic signed [3:0] prev_percep_wt_2,
    output logic signed [3:0] prev_percep_bias
);

    // Microcode address
    logic [3:0] addr;
    assign present_addr = addr;

    // Internal registers
    logic signed [3:0] w1, w2, bias;
    logic signed [3:0] wt1_update, wt2_update, bias_update;
    logic signed [3:0] prev_wt1_update, prev_wt2_update, prev_bias_update;
    logic signed [7:0] y_in_ext; // extended for accumulation
    logic signed [7:0] threshold_ext;
    logic signed [3:0] target;

    // gate targets
    logic signed [3:0] g1,g2,g3,g4;
    gate_target gt(.gate_select(gate_select), .o_1(g1), .o_2(g2), .o_3(g3), .o_4(g4));

    // outputs mapping
    assign percep_w1 = w1;
    assign percep_w2 = w2;
    assign percep_bias = bias;

    // defaults
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            addr <= 4'd0;
            w1 <= 4'sd0; w2 <= 4'sd0; bias <= 4'sd0;
            wt1_update <= 4'sd0; wt2_update <= 4'sd0; bias_update <= 4'sd0;
            prev_wt1_update <= 4'sd0; prev_wt2_update <= 4'sd0; prev_bias_update <= 4'sd0;
            prev_percep_wt_1 <= 4'sd0; prev_percep_wt_2 <= 4'sd0; prev_percep_bias <= 4'sd0;
            input_index <= 3'd0;
            stop <= 1'b0;
            y_in <= 4'sd0; y <= 4'sd0; target <= 4'sd0;
        end else begin
            // Microcode actions
            unique case (addr)
                4'd0: begin // Action 0: initialize
                    w1 <= 4'sd0; w2 <= 4'sd0; bias <= 4'sd0;
                    prev_wt1_update <= 4'sd0; prev_wt2_update <= 4'sd0; prev_bias_update <= 4'sd0;
                    prev_percep_wt_1 <= 4'sd0; prev_percep_wt_2 <= 4'sd0; prev_percep_bias <= 4'sd0;
                    input_index <= 3'd0;
                    stop <= 1'b0;
                    addr <= 4'd1;
                end
                4'd1: begin // Action 1: compute y_in and y
                    // extend threshold and compute extended sum
                    threshold_ext <= {{4{threshold[3]}}, threshold};
                    y_in_ext <= $signed({{4{bias[3]}}, bias})
                              + ($signed({{4{w1[3]}}, w1}) * $signed({{4{x1[3]}}, x1}))
                              + ($signed({{4{w2[3]}}, w2}) * $signed({{4{x2[3]}}, x2}));
                    // assign lower 4 bits as y_in (signed)
                    y_in <= y_in_ext[3:0];
                    if (y_in_ext > threshold_ext)
                        y <= 4'sd1;
                    else if (y_in_ext < threshold_ext)
                        y <= -4'sd1;
                    else
                        y <= 4'sd0;
                    addr <= 4'd2;
                end
                4'd2: begin // Action 2: select target based on input_index
                    case (input_index)
                        3'd0: target <= g1;
                        3'd1: target <= g2;
                        3'd2: target <= g3;
                        3'd3: target <= g4;
                        default: target <= 4'sd0;
                    endcase
                    addr <= 4'd3;
                end
                4'd3: begin // Action 3: update weights and bias if y != target
                    // store previous percep values
                    prev_percep_wt_1 <= w1;
                    prev_percep_wt_2 <= w2;
                    prev_percep_bias <= bias;

                    if (y != target && learning_rate) begin
                        // updates are learning_rate * x * target (lr is 1-bit)
                        wt1_update <= ($signed(x1) * $signed(target));
                        wt2_update <= ($signed(x2) * $signed(target));
                        bias_update <= $signed(target);
                    end else begin
                        wt1_update <= 4'sd0;
                        wt2_update <= 4'sd0;
                        bias_update <= 4'sd0;
                    end

                    // apply updates (saturating to 4-bit signed by truncation)
                    w1 <= $signed(w1 + wt1_update);
                    w2 <= $signed(w2 + wt2_update);
                    bias <= $signed(bias + bias_update);

                    addr <= 4'd4;
                end
                4'd4: begin // Action 4: compare current updates with previous updates
                    if ((wt1_update == prev_wt1_update) && (wt2_update == prev_wt2_update) && (bias_update == prev_bias_update)) begin
                        stop <= 1'b1;
                    end else begin
                        stop <= 1'b0;
                        prev_wt1_update <= wt1_update;
                        prev_wt2_update <= wt2_update;
                        prev_bias_update <= bias_update;
                    end
                    addr <= 4'd5;
                end
                4'd5: begin // Action 5: finalize and prepare next input
                    // increment input index modulo 4
                    if (!stop) begin
                        if (input_index == 3'd3) input_index <= 3'd0;
                        else input_index <= input_index + 3'd1;
                        // continue microcode to compute next sample
                        addr <= 4'd1;
                    end else begin
                        // hold at final microcode address
                        addr <= 4'd5;
                    end
                end
                default: begin
                    addr <= 4'd0;
                end
            endcase
        end
    end

endmodule

/* verilator lint_off DECLFILENAME */
module gate_target(
    input  logic [1:0] gate_select,
    output logic signed [3:0] o_1, o_2, o_3, o_4
);
    always_comb begin
        case(gate_select)
            2'b00: begin // AND
                o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
            end
            2'b01: begin // OR
                o_1 = 4'sd1; o_2 = 4'sd1; o_3 = 4'sd1; o_4 = -4'sd1;
            end
            2'b10: begin // NAND (as specified)
                o_1 = 4'sd1; o_2 = 4'sd1; o_3 = 4'sd1; o_4 = -4'sd1;
            end
            2'b11: begin // NOR
                o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
            end
            default: begin
                o_1 = 4'sd0; o_2 = 4'sd0; o_3 = 4'sd0; o_4 = 4'sd0;
            end
        endcase
    end
endmodule
/* verilator lint_on DECLFILENAME */
