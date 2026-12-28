// restoring_division.sv
// Restoring division algorithm, parameterizable width
module restoring_division #(
    parameter WIDTH = 6
) (
    input  clk,
    input  rst, // active-low asynchronous reset
    input  start,
    input  [WIDTH-1:0] dividend,
    input  [WIDTH-1:0] divisor,
    output reg [WIDTH-1:0] quotient,
    output reg [WIDTH-1:0] remainder,
    output reg valid
);

    // Determine iteration count: WIDTH if power of two, else WIDTH+1
    localparam is_pow2 = (WIDTH & (WIDTH-1)) == 0;
    localparam int ITER = WIDTH + (is_pow2 ? 0 : 1);
    // Internal registers
    reg [WIDTH-1:0] dividend_reg;
    reg [WIDTH-1:0] divisor_reg;
    reg [WIDTH-1:0] rem_reg;
    reg [WIDTH-1:0] quot_reg;

    reg busy;
    integer cnt;

    // temporaries used in the iteration
    reg                 next_div_bit;
    reg [WIDTH:0]       rem_shift;
    reg [WIDTH:0]       trial;
    reg                 qbit;

    // Sequential logic with active-low asynchronous reset
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            dividend_reg <= '0;
            divisor_reg  <= '0;
            rem_reg      <= '0;
            quot_reg     <= '0;
            cnt          <= '0;
            busy         <= 1'b0;
            valid        <= 1'b0;
            quotient     <= '0;
            remainder    <= '0;
        end else begin
            // default: clear valid unless produced this cycle
            if (valid)
                valid <= 1'b0;

            if (!busy) begin
                if (start) begin
                    // Load inputs and initialize
                    dividend_reg <= dividend;
                    divisor_reg  <= divisor;
                    rem_reg      <= '0;
                    quot_reg     <= '0;
                    cnt          <= '0;
                    busy         <= 1'b1;
                    valid        <= 1'b0;
                end
            end else begin
                // Perform one restoring-division iteration
                // pick next dividend bit (MSB first)
                if (cnt < WIDTH)
                    next_div_bit <= dividend_reg[WIDTH-1 - cnt];
                else
                    next_div_bit <= 1'b0;

                rem_shift <= {rem_reg[WIDTH-1:0], next_div_bit};

                trial <= rem_shift - {1'b0, divisor_reg};

                if (!trial[WIDTH]) begin
                    // subtraction non-negative
                    rem_reg <= trial[WIDTH-1:0];
                    qbit <= 1'b1;
                end else begin
                    // restore
                    rem_reg <= rem_shift[WIDTH-1:0];
                    qbit <= 1'b0;
                end

                // shift quotient left and append qbit
                quot_reg <= {quot_reg[WIDTH-2:0], qbit};

                // increment counter and check for completion
                cnt <= cnt + 1;
                if (cnt + 1 == ITER) begin
                    // finished this iteration, output results next
                    busy <= 1'b0;
                    valid <= 1'b1; // valid for one cycle
                    quotient <= quot_reg;
                    remainder <= rem_reg[WIDTH-1:0];
                end
            end
        end
    end

endmodule
