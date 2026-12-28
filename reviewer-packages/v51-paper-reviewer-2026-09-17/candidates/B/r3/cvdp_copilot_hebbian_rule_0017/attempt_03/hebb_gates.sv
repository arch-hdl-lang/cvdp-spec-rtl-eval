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
logic target_pos; // 1 => +1, 0 => -1
logic [1:0] sample_cnt;

// present_state registers (declare before use)
logic [3:0] present_state_r;
logic [3:0] next_state_r;

assign w1 = w1_r;
assign w2 = w2_r;
assign bias = bias_r;
assign present_state = present_state_r;
assign next_state = next_state_r;

// Compute gate target (1 => +1, 0 => -1) combinationally here to avoid
// potential cross-module simulation width/drive issues.
always_comb begin
    case (gate_sel_lat)
        2'b00: target_pos = ((x1 == 4'sd1) && (x2 == 4'sd1));
        2'b01: target_pos = ((x1 == 4'sd1) || (x2 == 4'sd1));
        2'b10: target_pos = !((x1 == 4'sd1) && (x2 == 4'sd1));
        2'b11: target_pos = !((x1 == 4'sd1) || (x2 == 4'sd1));
        default: target_pos = 1'b0;
    endcase
end

// Combinational deltas (products fit in 4 bits because inputs/target are +/-1)
logic signed [3:0] delta_w1, delta_w2, delta_b;
always_comb begin
    // target_pos encodes +1/-1; compute deltas accordingly to avoid width issues
    delta_w1 = target_pos ? x1 : -x1;
    delta_w2 = target_pos ? x2 : -x2;
    delta_b  = target_pos ? 4'sd1 : -4'sd1;
end

// Next-state logic
always_comb begin
    next_state_r = STATE_0;
    case (present_state_r)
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
