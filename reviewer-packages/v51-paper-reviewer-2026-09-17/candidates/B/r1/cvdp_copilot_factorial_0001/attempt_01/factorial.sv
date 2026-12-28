module factorial(
    input  logic        clk,
    input  logic        arst_n, // active low async reset
    input  logic [4:0]  num_in,
    input  logic        start,
    output logic        busy,
    output logic [63:0] fact,
    output logic        done
);

typedef enum logic [1:0] {S_IDLE=2'd0, S_BUSY=2'd1, S_DONE=2'd2} state_t;

state_t state;
logic [5:0] counter; // can hold 0..31
logic [63:0] acc;
logic [63:0] fact_reg;
// no separate saved input needed

assign fact = fact_reg;
assign busy = (state == S_BUSY);

always_ff @(posedge clk or negedge arst_n) begin
    if (!arst_n) begin
        state <= S_IDLE;
        counter <= 6'd0;
        acc <= 64'd1;
        fact_reg <= 64'd0;
        // outputs
        // busy is driven by state
        done <= 1'b0;
    end else begin
        // default: clear one-cycle signals
        done <= 1'b0;

        case (state)
            S_IDLE: begin
                if (start) begin
                    // sample num_in into counter on start (below)
                    acc <= 64'd1;
                    if (num_in == 5'd0) begin
                        // factorial(0) == 1, finish immediately
                        fact_reg <= 64'd1;
                        done <= 1'b1;
                        state <= S_DONE;
                        counter <= 6'd0;
                    end else begin
                        counter <= {1'b0, num_in};
                        state <= S_BUSY;
                    end
                end
            end

            S_BUSY: begin
                // perform one multiplication per cycle
                if (counter != 6'd0) begin
                    // multiply by current counter
                    if (counter == 6'd1) begin
                        // last iteration: produce result and go to DONE
                        fact_reg <= acc * counter;
                        acc <= acc * counter;
                        counter <= 6'd0;
                        done <= 1'b1;
                        state <= S_DONE;
                    end else begin
                        acc <= acc * counter;
                        counter <= counter - 6'd1;
                        // remain in BUSY
                    end
                end else begin
                    // should not happen: if counter 0, go to done
                    fact_reg <= acc;
                    done <= 1'b1;
                    state <= S_DONE;
                end
            end

            S_DONE: begin
                // one-cycle pulse of done was already produced when entering DONE
                // go back to IDLE next cycle
                state <= S_IDLE;
                // done default cleared at top
            end

            default: state <= S_IDLE;
        endcase
    end
end

endmodule
