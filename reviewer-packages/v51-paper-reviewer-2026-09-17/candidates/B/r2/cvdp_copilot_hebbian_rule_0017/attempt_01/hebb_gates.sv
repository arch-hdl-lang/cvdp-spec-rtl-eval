// hebb_gates.sv - Hebbian learning FSM implementation
module hebb_gates (
    input  logic        clk,
    input  logic        rst, // active low async reset
    input  logic        start,
    input  logic signed [3:0] a,
    input  logic signed [3:0] b,
    input  logic [1:0]  gate_select,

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
    logic signed [3:0] w1_reg, w2_reg, b_reg;
    logic signed [3:0] x1_reg, x2_reg; // captured inputs
    logic signed [3:0] t_reg; // target
    logic signed [3:0] delta_w1, delta_w2, delta_b;
    logic [1:0] iter_reg; // 0..3

    // Present state register
    logic [3:0] state_reg;

    // Combinational next state logic
    always_comb begin
        // default
        next_state = S0;
        case (state_reg)
            S0: next_state = start ? S1 : S0;
            S1: next_state = S2;
            S2: next_state = S3;
            S3: next_state = S4;
            S4: next_state = S5;
            S5: next_state = S6;
            S6: next_state = S7;
            S7: next_state = S8;
            S8: next_state = S9;
            S9: next_state = (iter_reg < 2'd3) ? S1 : S10;
            S10: next_state = S0;
            default: next_state = S0;
        endcase
    end

    // Gate target combinational module instance
    logic signed [3:0] t_comb;
    gate_target gt(.x1(x1_reg), .x2(x2_reg), .gate_select(gate_select), .t(t_comb));

    // Sequential logic: state progression, captures, computes, updates
    always_ff @(posedge clk or negedge rst) begin
        if (!rst) begin
            state_reg <= S0;
            iter_reg <= 2'd0;
            w1_reg <= 4'sd0;
            w2_reg <= 4'sd0;
            b_reg  <= 4'sd0;
            x1_reg <= 4'sd0;
            x2_reg <= 4'sd0;
            t_reg  <= 4'sd0;
            delta_w1 <= 4'sd0;
            delta_w2 <= 4'sd0;
            delta_b  <= 4'sd0;
        end else begin
            // update present state
            state_reg <= next_state;

            // On a rising edge whose previous present_state was S0, initialize weights (as spec)
            if (state_reg == S0) begin
                w1_reg <= 4'sd0;
                w2_reg <= 4'sd0;
                b_reg  <= 4'sd0;
                iter_reg <= 2'd0;
            end

            // Capture inputs when previous present_state was S1
            if (state_reg == S1) begin
                x1_reg <= a;
                x2_reg <= b;
            end

            // During states S2..S6 we allow target assignment; capture at S6
            if (state_reg == S6) begin
                t_reg <= t_comb;
            end

            // Compute deltas in S7
            if (state_reg == S7) begin
                // Compute deltas. Inputs and targets are bipolar (+1/-1), so product
                // is also +1 or -1. Avoid wide multiplication to keep bitwidths clean.
                delta_w1 <= (x1_reg == t_reg) ? 4'sd1 : -4'sd1;
                delta_w2 <= (x2_reg == t_reg) ? 4'sd1 : -4'sd1;
                delta_b  <= t_reg;
            end

            // Update weights and bias on rising edge whose previous present_state was S8
            if (state_reg == S8) begin
                // Modular 4-bit signed addition (wrap-around happens naturally)
                w1_reg <= $signed(w1_reg) + $signed(delta_w1);
                w2_reg <= $signed(w2_reg) + $signed(delta_w2);
                b_reg  <= $signed(b_reg)  + $signed(delta_b);
            end

            // Increment iteration counter in S9
            if (state_reg == S9) begin
                iter_reg <= iter_reg + 2'd1;
            end

        end
    end

    // Output assignment
    assign present_state = state_reg;
    assign w1 = w1_reg;
    assign w2 = w2_reg;
    assign bias = b_reg;

endmodule

// gate_target: produce bipolar target (+1 / -1) based on gate_select and captured inputs
/* verilator lint_off DECLFILENAME */
module gate_target (
    input  logic signed [3:0] x1,
    input  logic signed [3:0] x2,
    input  logic [1:0] gate_select,
    output logic signed [3:0] t
);
    // Interpret +1 as true, -1 as false
    logic b1, b2;
    always_comb begin
        b1 = (x1 == 4'sd1);
        b2 = (x2 == 4'sd1);
        case (gate_select)
            2'b00: t = (b1 & b2) ? 4'sd1 : -4'sd1; // AND
            2'b01: t = (b1 | b2) ? 4'sd1 : -4'sd1; // OR
            2'b10: t = ~(b1 & b2) ? 4'sd1 : -4'sd1; // NAND
            2'b11: t = ~(b1 | b2) ? 4'sd1 : -4'sd1; // NOR
            default: t = -4'sd1;
        endcase
    end
endmodule
/* verilator lint_on DECLFILENAME */
