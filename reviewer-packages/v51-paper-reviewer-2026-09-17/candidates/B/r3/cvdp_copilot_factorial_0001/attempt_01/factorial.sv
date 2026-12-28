// Factorial computation module
module factorial(
    input  clk,
    input  arst_n, // asynchronous active-low reset
    input  [4:0] num_in,
    input  start,

    output busy,
    output done,
    output [63:0] fact
);

    // Use Verilog-2001 compatible types
    // inputs are wires by default; outputs will be regs driven below
    reg busy_reg;
    reg done_reg;
    reg [63:0] fact_reg;
    assign busy = busy_reg;
    assign done = done_reg;
    assign fact = fact_reg;

    // FSM states
    // FSM states
    localparam [1:0] S_IDLE = 2'b00, S_BUSY = 2'b01, S_DONE = 2'b10;
    reg [1:0] state, next_state;

    // internal registers
    reg [4:0] cnt_reg;
    reg [63:0] acc_reg;
    // combinational multiply result
    wire [63:0] mult_res;
    assign mult_res = acc_reg * cnt_reg;

    // Combinational next-state logic
    always @(*) begin
        next_state = state;
        // default next-state remains
        case (state)
            S_IDLE: begin
                if (start) begin
                    if (num_in == 5'd0) begin
                        // zero factorial: immediate done next cycle
                        next_state = S_DONE;
                        // result will be set in sequential on start
                    end else begin
                        // capture and begin busy computation
                        next_state = S_BUSY;
                        // cnt_reg and acc_reg set in sequential on start
                    end
                end
            end

            S_BUSY: begin
                if (cnt_reg == 5'd0) begin
                    // finished, move to done
                    next_state = S_DONE;
                end else begin
                    next_state = S_BUSY;
                    // during BUSY, we will multiply by cnt each cycle in sequential block
                end
            end

            S_DONE: begin
                // done is one cycle; go back to IDLE
                next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase
    end

    // Sequential: state and registers update
    always @(posedge clk or negedge arst_n) begin
        if (!arst_n) begin
            state    <= S_IDLE;
            cnt_reg  <= 5'd0;
            acc_reg  <= 64'd0;
            done_reg <= 1'b0;
            busy_reg <= 1'b0;
            fact_reg <= 64'd0;
        end else begin
            // update state
            state <= next_state;
            // done is one-cycle pulse when next_state indicates DONE
            done_reg <= (next_state == S_DONE);
            // busy follows current state being BUSY
            busy_reg <= (next_state == S_BUSY) ? 1'b1 : (state == S_BUSY ? 1'b1 : 1'b0);

            case (state)
                S_IDLE: begin
                    if (start) begin
                        if (num_in == 5'd0) begin
                            acc_reg <= 64'd1; // immediate result for 0!
                            cnt_reg <= 5'd0;
                        end else begin
                            acc_reg <= 64'd1; // initialize accumulator
                            cnt_reg <= num_in; // will start multiplying in BUSY cycles
                        end
                    end
                end

                S_BUSY: begin
                    if (cnt_reg != 5'd0) begin
                        acc_reg <= mult_res;
                        cnt_reg <= cnt_reg - 5'd1;
                    end
                end

                S_DONE: begin
                    // latch result to output register
                    fact_reg <= acc_reg;
                end

                default: begin end
            endcase
            // when entering DONE from IDLE (num==0) or from BUSY, ensure fact_reg updated
            if (next_state == S_DONE) begin
                fact_reg <= (num_in == 5'd0 && state == S_IDLE && start) ? 64'd1 : acc_reg;
            end
        end
    end

    // outputs driven by regs above (busy_reg/done_reg/fact_reg)

endmodule
