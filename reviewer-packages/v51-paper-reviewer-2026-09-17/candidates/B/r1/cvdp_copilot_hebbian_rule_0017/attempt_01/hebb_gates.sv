// hebb_gates.sv
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off DECLFILENAME */
module hebb_gates(
    input  logic clk,
    input  logic rst, // active-low asynchronous reset
    input  logic start,
    input  logic signed [3:0] a,
    input  logic signed [3:0] b,
    input  logic [1:0] gate_select,
    output logic signed [3:0] w1,
    output logic signed [3:0] w2,
    output logic signed [3:0] bias,
    output logic [3:0] present_state,
    output logic [3:0] next_state
);
    // State encoding
    localparam logic [3:0]
        S0  = 4'd0,
        S1  = 4'd1,
        S2  = 4'd2,
        S3  = 4'd3,
        S4  = 4'd4,
        S5  = 4'd5,
        S6  = 4'd6,
        S7  = 4'd7,
        S8  = 4'd8,
        S9  = 4'd9,
        S10 = 4'd10;

    // Internal registers
    logic signed [3:0] x1_reg, x2_reg;
    logic signed [3:0] t_reg;
    logic [1:0] sample_cnt; // 0..3

    // Deltas (4-bit modular signed)
    logic signed [3:0] delta_w1;
    logic signed [3:0] delta_w2;
    logic signed [3:0] delta_b;

    // Instantiate target module (combinational)
    logic signed [3:0] t_comb;

    // Next state combinational logic (Moore FSM)
    always_comb begin
        next_state = present_state;
        unique case (present_state)
            S0:  next_state = start ? S1 : S0;
            S1:  next_state = S2;
            S2:  next_state = S3;
            S3:  next_state = S4;
            S4:  next_state = S5;
            S5:  next_state = S6;
            S6:  next_state = S7;
            S7:  next_state = S8;
            S8:  next_state = S9;
            S9:  next_state = (sample_cnt == 2'd3) ? S10 : S1;
            S10: next_state = S0;
            default: next_state = S0;
        endcase
    end

    // Combine compute delta in combinational based on latched x and t_reg
    logic signed [7:0] prod_w1_8, prod_w2_8;
    always_comb begin
        prod_w1_8 = $signed(x1_reg) * $signed(t_reg);
        prod_w2_8 = $signed(x2_reg) * $signed(t_reg);
        delta_w1 = prod_w1_8[3:0];
        delta_w2 = prod_w2_8[3:0];
        delta_b  = t_reg;
    end

    // Sequential logic: state progression, capture inputs, latch target, compute and update
    always_ff @(posedge clk or negedge rst) begin
        if (!rst) begin
            present_state <= S0;
            sample_cnt <= 2'd0;
            x1_reg <= 4'sd0;
            x2_reg <= 4'sd0;
            t_reg <= 4'sd0;
            w1 <= 4'sd0;
            w2 <= 4'sd0;
            bias <= 4'sd0;
        end else begin
            present_state <= next_state;

            // Capture inputs when previous present_state was S1 (i.e., on rising edge where present_state==S1)
            if (present_state == S1) begin
                x1_reg <= a;
                x2_reg <= b;
            end

            // Latch target across states 2..6; we'll capture at S6 so it's stable for delta computation
            if (present_state == S6) begin
                t_reg <= t_comb;
            end

            // Update weights and bias on rising edge whose previous present_state was S8
            if (present_state == S8) begin
                // perform modular 4-bit additions by taking lower 4 bits of wider sums
                logic signed [4:0] sum5_1;
                logic signed [4:0] sum5_2;
                logic signed [4:0] sum5_3;
                logic signed [3:0] sum1;
                logic signed [3:0] sum2;
                logic signed [3:0] sumb;
                sum5_1 = $signed(w1) + $signed(delta_w1);
                sum5_2 = $signed(w2) + $signed(delta_w2);
                sum5_3 = $signed(bias) + $signed(delta_b);
                sum1 = sum5_1[3:0];
                sum2 = sum5_2[3:0];
                sumb = sum5_3[3:0];
                w1 <= sum1;
                w2 <= sum2;
                bias <= sumb;
            end

            // On S9, increment sample counter (after update)
            if (present_state == S9) begin
                if (sample_cnt == 2'd3) begin
                    sample_cnt <= 2'd0;
                end else begin
                    sample_cnt <= sample_cnt + 2'd1;
                end
            end
        end
    end

    // Instantiate target module using current latched inputs (keeps combinational t_comb)
    gate_target gt_inst(.x1(x1_reg), .x2(x2_reg), .sel(gate_select), .t(t_comb));

endmodule

// gate_target module placed after top-level to satisfy filename warning
module gate_target(
    input  logic signed [3:0] x1,
    input  logic signed [3:0] x2,
    input  logic [1:0] sel,
    output logic signed [3:0] t
);
    logic a_pos, b_pos, outp;
    always_comb begin
        a_pos = (x1 == 4'sd1);
        b_pos = (x2 == 4'sd1);
        case (sel)
            2'b00: outp = a_pos & b_pos; // AND
            2'b01: outp = a_pos | b_pos; // OR
            2'b10: outp = ~(a_pos & b_pos); // NAND
            2'b11: outp = ~(a_pos | b_pos); // NOR
            default: outp = 1'b0;
        endcase
        t = outp ? 4'sd1 : -4'sd1;
    end
endmodule

/* verilator lint_on DECLFILENAME */
/* verilator lint_on UNUSEDSIGNAL */
