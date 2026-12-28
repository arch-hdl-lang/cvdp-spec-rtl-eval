module cvdp_copilot_bus_arbiter (
    input  wire reset,
    input  wire clk,
    input  wire req1,
    input  wire req2,
    output reg  grant1,
    output reg  grant2
);

    // State encoding
    localparam IDLE    = 3'b000,
               GRANT_1 = 3'b001,
               GRANT_2 = 3'b010,
               CLEAR   = 3'b011;

    // State registers
    reg [2:0] state;
    reg [2:0] next_state;

    // Sequential logic for state transition (asynchronous reset)
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Combinational logic for next state
    always @(*) begin
        // Default: hold
        next_state = state;

        case (state)
            IDLE: begin
                // If both, prioritize req2
                if (req2) begin
                    next_state = GRANT_2;
                end else if (req1) begin
                    next_state = GRANT_1;
                end else begin
                    next_state = IDLE;
                end
            end

            GRANT_1: begin
                // If req2 asserts, preempt and grant req2
                if (req2) begin
                    next_state = GRANT_2;
                end else if (!req1) begin
                    // req1 deasserted -> clear grants first
                    next_state = CLEAR;
                end else begin
                    next_state = GRANT_1;
                end
            end

            GRANT_2: begin
                // Hold grant while req2 asserted.
                // If req2 deasserts and req1 is active, go directly to GRANT_1
                if (!req2) begin
                    if (req1) begin
                        next_state = GRANT_1;
                    end else begin
                        next_state = CLEAR;
                    end
                end else begin
                    next_state = GRANT_2;
                end
            end

            CLEAR: begin
                // After clearing, if requests present, go to appropriate grant
                if (req2) begin
                    next_state = GRANT_2;
                end else if (req1) begin
                    next_state = GRANT_1;
                end else begin
                    next_state = IDLE;
                end
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end

    // Output logic: grants follow the next_state (registered outputs)
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            grant1 <= 1'b0;
            grant2 <= 1'b0;
        end else begin
            case (next_state)
                GRANT_1: begin
                    grant1 <= 1'b1;
                    grant2 <= 1'b0;
                end
                GRANT_2: begin
                    grant1 <= 1'b0;
                    grant2 <= 1'b1;
                end
                default: begin
                    // IDLE and CLEAR: no grants
                    grant1 <= 1'b0;
                    grant2 <= 1'b0;
                end
            endcase
        end
    end

endmodule
