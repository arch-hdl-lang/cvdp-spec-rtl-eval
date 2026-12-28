// cvdp_copilot_bus_arbiter.sv
// Bus arbiter FSM: grants access to two requesters, prioritizes req2.
module cvdp_copilot_bus_arbiter (
    input  wire reset, // asynchronous active-high reset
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
        // default: hold state
        next_state = state;

        case (state)
            IDLE: begin
                if (req2)
                    next_state = GRANT_2; // priority to req2
                else if (req1)
                    next_state = GRANT_1;
                else
                    next_state = IDLE;
            end

            GRANT_1: begin
                if (req2)
                    next_state = GRANT_2; // takeover by higher priority
                else if (!req1)
                    next_state = CLEAR;   // need to clear grants first
                else
                    next_state = GRANT_1;
            end

            GRANT_2: begin
                // If req2 deasserts and req1 is waiting, immediately grant to req1.
                if (!req2) begin
                    if (req1)
                        next_state = GRANT_1; // handoff to req1 without intermediate CLEAR
                    else
                        next_state = CLEAR;   // otherwise go to CLEAR
                end else
                    next_state = GRANT_2;
            end

            CLEAR: begin
                // Clear grants, then evaluate new requests with priority
                if (req2)
                    next_state = GRANT_2;
                else if (req1)
                    next_state = GRANT_1;
                else
                    next_state = IDLE;
            end

            default: begin
                next_state = IDLE;
            end
        endcase
    end

    // Output logic: update grants synchronously with clock; async reset clears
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
                    grant1 <= 1'b0;
                    grant2 <= 1'b0;
                end
            endcase
        end
    end

endmodule
