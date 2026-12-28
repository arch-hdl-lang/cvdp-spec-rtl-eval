// hebb_gates.sv
module hebb_gates(
    input  logic        clk,
    input  logic        rst, // active-low asynchronous reset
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
    STATE_0 = 4'd0,
    STATE_1 = 4'd1,
    STATE_2 = 4'd2,
    STATE_3 = 4'd3,
    STATE_4 = 4'd4,
    STATE_5 = 4'd5,
    STATE_6 = 4'd6,
    STATE_7 = 4'd7,
    STATE_8 = 4'd8,
    STATE_9 = 4'd9,
    STATE_10= 4'd10;

// Internal registers
logic signed [3:0] w1_r, w2_r, bias_r;
logic signed [3:0] x1, x2;
logic [1:0] gate_sel_lat;
logic [1:0] sample_cnt;
logic signed [3:0] target;

// present_state registers (declare before use)
logic [3:0] present_state_r;
logic [3:0] next_state_r;

assign w1 = w1_r;
assign w2 = w2_r;
assign bias = bias_r;
assign present_state = present_state_r;
assign next_state = next_state_r;

// Instantiate gate target module (combinational)
gate_target gt_inst(.x1(x1), .x2(x2), .gate_sel(gate_sel_lat), .target(target));

// Combinational deltas (products fit in 4 bits because inputs/target are +/-1)
logic signed [3:0] delta_w1, delta_w2, delta_b;
always_comb begin
    delta_w1 = x1 * target;
    delta_w2 = x2 * target;
    delta_b  = target;
end

// Next-state logic
always_comb begin
    next_state_r = STATE_0;
    unique case (present_state_r)
        STATE_0: next_state_r = start ? STATE_1 : STATE_0;
        STATE_1: next_state_r = STATE_2;
        STATE_2: next_state_r = STATE_3;
        STATE_3: next_state_r = STATE_4;
        STATE_4: next_state_r = STATE_5;
        STATE_5: next_state_r = STATE_6;
        STATE_6: next_state_r = STATE_7;
        STATE_7: next_state_r = STATE_8;
        STATE_8: next_state_r = STATE_9;
        STATE_9: next_state_r = (sample_cnt == 2'd3) ? STATE_10 : STATE_1;
        STATE_10: next_state_r = STATE_0;
        default: next_state_r = STATE_0;
    endcase
end

// Sequential logic with async active-low reset
always_ff @(posedge clk or negedge rst) begin
    if (!rst) begin
        present_state_r <= STATE_0;
        w1_r <= 4'sd0;
        w2_r <= 4'sd0;
        bias_r <= 4'sd0;
        x1 <= 4'sd0;
        x2 <= 4'sd0;
        gate_sel_lat <= 2'd0;
        sample_cnt <= 2'd0;
    end else begin
        present_state_r <= next_state_r;

        // On being in STATE_0 at a clock edge, initialize weights/bias and counters
        if (present_state_r == STATE_0) begin
            w1_r <= 4'sd0;
            w2_r <= 4'sd0;
            bias_r <= 4'sd0;
            sample_cnt <= 2'd0;
        end

        // Capture inputs when in STATE_1 (previous present_state was 1)
        if (present_state_r == STATE_1) begin
            x1 <= a;
            x2 <= b;
            gate_sel_lat <= gate_select;
        end

        // Compute deltas are combinational; update on STATE_8 edge
        if (present_state_r == STATE_8) begin
            // perform modular signed 4-bit arithmetic (assigning truncates)
            w1_r <= w1_r + delta_w1;
            w2_r <= w2_r + delta_w2;
            bias_r <= bias_r + delta_b;
        end

        // Increment sample counter on STATE_9 edge
        if (present_state_r == STATE_9) begin
            if (sample_cnt == 2'd3) sample_cnt <= 2'd3;
            else sample_cnt <= sample_cnt + 1'b1;
        end
    end
end

endmodule

// Gate target combinational module
/* verilator lint_off DECLFILENAME */
module gate_target(
    input  logic signed [3:0] x1,
    input  logic signed [3:0] x2,
    input  logic [1:0] gate_sel,
    output logic signed [3:0] target
);
    // Interpret +1 as true, anything else as false (spec: only +/-1 used)
    logic a_pos = (x1 == 4'sd1);
    logic b_pos = (x2 == 4'sd1);
    always_comb begin
        case (gate_sel)
            2'b00: target = (a_pos && b_pos) ? 4'sd1 : -4'sd1; // AND
            2'b01: target = (a_pos || b_pos) ? 4'sd1 : -4'sd1; // OR
            2'b10: target = !(a_pos && b_pos) ? 4'sd1 : -4'sd1; // NAND
            2'b11: target = !(a_pos || b_pos) ? 4'sd1 : -4'sd1; // NOR
            default: target = -4'sd1;
        endcase
    end
endmodule
/* verilator lint_on DECLFILENAME */
