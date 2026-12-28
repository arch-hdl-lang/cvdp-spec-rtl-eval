// cvdp_copilot_bus_arbiter.sv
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

    reg [2:0] state;
    reg [2:0] next_state;

    // Sequential state register with asynchronous reset
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // Combinational next-state logic
    always @(*) begin
        next_state = state; // default
        case (state)
            IDLE: begin
                if (req2) begin
                    next_state = GRANT_2; // priority to req2
                end else if (req1) begin
                    next_state = GRANT_1;
                end else begin
                    next_state = IDLE;
                end
            end

            GRANT_1: begin
                if (req2) begin
                    next_state = GRANT_2; // preempt by req2
                end else if (req1) begin
                    next_state = GRANT_1; // remain
                end else begin
                    next_state = CLEAR; // go to clear when req1 deasserts
                end
            end

            GRANT_2: begin
                if (req2) begin
                    next_state = GRANT_2; // remain while req2 asserted
                end else if (req1) begin
                    // if req2 deasserts but req1 is active, grant back to req1
                    next_state = GRANT_1;
                end else begin
                    next_state = CLEAR; // go to clear when no requests
                end
            end

            CLEAR: begin
                // Clear grants, then serve any pending request (req2 priority)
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

    // Output logic: driven on clock (registered outputs) with async reset
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            grant1 <= 1'b0;
            grant2 <= 1'b0;
        end else begin
            case (next_state)
                IDLE: begin
                    grant1 <= 1'b0;
                    grant2 <= 1'b0;
                end

                GRANT_1: begin
                    grant1 <= 1'b1;
                    grant2 <= 1'b0;
                end

                GRANT_2: begin
                    grant1 <= 1'b0;
                    grant2 <= 1'b1;
                end

                CLEAR: begin
                    grant1 <= 1'b0;
                    grant2 <= 1'b0;
                end

                default: begin
                    grant1 <= 1'b0;
                    grant2 <= 1'b0;
                end
            endcase
        end
    end

endmodule
