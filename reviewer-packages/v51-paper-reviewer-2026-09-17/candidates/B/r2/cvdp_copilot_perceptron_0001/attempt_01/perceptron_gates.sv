// perceptron_gates.sv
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

    // Internal registers
    logic signed [3:0] wt1_update, wt2_update, bias_update;
    logic signed [3:0] prev_wt1_update, prev_wt2_update, prev_bias_update;
    // temporary extended sum no longer kept as persistent reg
    logic signed [3:0] target;
    logic signed [3:0] t1,t2,t3,t4;
    logic init_done;

    // instantiate gate target (defined below)
    gate_target gt(.gate_select(gate_select), .o_1(t1), .o_2(t2), .o_3(t3), .o_4(t4));

    // Microcode sequencing and state machine
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            present_addr <= 4'd0;
            percep_w1 <= 4'sd0;
            percep_w2 <= 4'sd0;
            percep_bias <= 4'sd0;
            prev_percep_wt_1 <= 4'sd0;
            prev_percep_wt_2 <= 4'sd0;
            prev_percep_bias <= 4'sd0;
            prev_wt1_update <= 4'sd0;
            prev_wt2_update <= 4'sd0;
            prev_bias_update <= 4'sd0;
            wt1_update <= 4'sd0;
            wt2_update <= 4'sd0;
            bias_update <= 4'sd0;
            input_index <= 3'd0;
            stop <= 1'b0;
            y_in <= 4'sd0;
            y <= 4'sd0;
            init_done <= 1'b0;
            
        end else begin
            // Default present_addr sequencing when not stopped: loop 1..5 after first initialization
            if (stop) begin
                present_addr <= 4'd5;
            end else begin
                if (present_addr == 4'd5)
                    present_addr <= 4'd1;
                else
                    present_addr <= present_addr + 4'd1;
            end

            case (present_addr)
                4'd0: begin // Action 0: Initialize weights and bias to zero (only first time)
                    if (!init_done) begin
                        percep_w1 <= 4'sd0;
                        percep_w2 <= 4'sd0;
                        percep_bias <= 4'sd0;
                        prev_percep_wt_1 <= 4'sd0;
                        prev_percep_wt_2 <= 4'sd0;
                        prev_percep_bias <= 4'sd0;
                        prev_wt1_update <= 4'sd0;
                        prev_wt2_update <= 4'sd0;
                        prev_bias_update <= 4'sd0;
                        input_index <= 3'd0;
                        stop <= 1'b0;
                        init_done <= 1'b1;
                    end
                end
                4'd1: begin // Action 1: Compute y_in and y
                    // compute weighted sum: bias + x1*w1 + x2*w2
                    // use a temporary to avoid ordering issues
                    logic signed [7:0] tmp_sum;
                    tmp_sum = $signed({{4{percep_bias[3]}},percep_bias})
                              + ($signed(percep_w1) * $signed(x1))
                              + ($signed(percep_w2) * $signed(x2));
                    // narrow to 4-bit signed output
                    y_in <= tmp_sum[3:0];
                    // thresholding: three-valued output
                    if (tmp_sum > $signed({{4{threshold[3]}},threshold})) begin
                        y <= 4'sd1;
                    end else if (tmp_sum == $signed({{4{threshold[3]}},threshold})) begin
                        y <= 4'sd0;
                    end else begin
                        y <= -4'sd1;
                    end
                end
                4'd2: begin // Action 2: Select target based on input_index
                    unique case (input_index)
                        3'd0: target <= t1;
                        3'd1: target <= t2;
                        3'd2: target <= t3;
                        3'd3: target <= t4;
                        default: target <= 4'sd0;
                    endcase
                end
                4'd3: begin // Action 3: Update weights and bias if y != target
                    if (y != target) begin
                        if (learning_rate) begin
                            wt1_update <= $signed(x1) * $signed(target);
                            wt2_update <= $signed(x2) * $signed(target);
                            bias_update <= $signed(target);
                        end else begin
                            wt1_update <= 4'sd0;
                            wt2_update <= 4'sd0;
                            bias_update <= 4'sd0;
                        end
                    end else begin
                        wt1_update <= 4'sd0;
                        wt2_update <= 4'sd0;
                        bias_update <= 4'sd0;
                    end
                end
                4'd4: begin // Action 4: Compare current and previous updates to determine convergence
                    if ((wt1_update == prev_wt1_update) && (wt2_update == prev_wt2_update) && (bias_update == prev_bias_update)) begin
                        stop <= 1'b1;
                    end else begin
                        prev_wt1_update <= wt1_update;
                        prev_wt2_update <= wt2_update;
                        prev_bias_update <= bias_update;
                    end
                end
                4'd5: begin // Action 5: Finalize updates and prepare for next input
                    // store previous percep weights/bias
                    prev_percep_wt_1 <= percep_w1;
                    prev_percep_wt_2 <= percep_w2;
                    prev_percep_bias <= percep_bias;
                    // apply updates
                    percep_w1 <= $signed(percep_w1) + $signed(wt1_update);
                    percep_w2 <= $signed(percep_w2) + $signed(wt2_update);
                    percep_bias <= $signed(percep_bias) + $signed(bias_update);
                    // advance input index
                    if (input_index == 3'd3) input_index <= 3'd0; else input_index <= input_index + 3'd1;
                end
                default: begin end
            endcase
        end
    end

endmodule

// gate_target defined after top module to avoid filename warning
/* verilator lint_off DECLFILENAME */
module gate_target(
    input  logic [1:0] gate_select,
    output logic signed [3:0] o_1,
    output logic signed [3:0] o_2,
    output logic signed [3:0] o_3,
    output logic signed [3:0] o_4
);
    always_comb begin
        unique case(gate_select)
            2'b00: begin // AND
                o_1 = 4'sd1; o_2 = -4'sd1; o_3 = -4'sd1; o_4 = -4'sd1;
            end
            2'b01: begin // OR
                o_1 = 4'sd1; o_2 = 4'sd1; o_3 = 4'sd1; o_4 = -4'sd1;
            end
            2'b10: begin // NAND (spec mapping)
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
