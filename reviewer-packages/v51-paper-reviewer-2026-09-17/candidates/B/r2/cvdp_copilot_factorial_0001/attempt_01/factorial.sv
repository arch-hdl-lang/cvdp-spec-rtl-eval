module factorial (
    input  clk,
    input  arst_n, // active-low async reset
    input  [4:0] num_in,
    input  start,
    output busy,
    output done,
    output [63:0] fact
);

    // state encoding
    localparam S_IDLE = 2'd0;
    localparam S_BUSY = 2'd1;
    localparam S_DONE = 2'd2;

    reg [1:0] state, next_state;

    // internal registers
    reg [4:0] counter; // remaining multiplier (counts down to 0)
    reg [63:0] acc;    // accumulator for factorial

    // Sequential state and datapath
    always @(posedge clk or negedge arst_n) begin
        if (!arst_n) begin
            state   <= S_IDLE;
            counter <= 5'd0;
            acc     <= 64'd1;
        end else begin
            state <= next_state;

            case (state)
                S_IDLE: begin
                    if (start) begin
                        // capture input and prepare for calculation
                        counter <= num_in;
                        acc     <= 64'd1; // start product
                    end
                end

                S_BUSY: begin
                    if (counter != 5'd0) begin
                        // multiply by current counter and decrement
                        acc     <= acc * counter;
                        counter <= counter - 5'd1;
                    end
                end

                S_DONE: begin
                    // hold result until returning to IDLE
                end

                default: begin
                    // safety
                end
            endcase
        end
    end

    // Next-state logic
    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE: begin
                if (start) begin
                    // Move to BUSY; BUSY->DONE will occur when counter reaches 0
                    next_state = S_BUSY;
                end
            end

            S_BUSY: begin
                if (counter == 5'd0)
                    next_state = S_DONE;
                else
                    next_state = S_BUSY;
            end

            S_DONE: begin
                // assert done for one cycle, then return to IDLE
                next_state = S_IDLE;
            end

            default: next_state = S_IDLE;
        endcase
    end

    // outputs
    assign busy = (state == S_BUSY);
    assign done = (state == S_DONE);
    assign fact = acc;

endmodule
