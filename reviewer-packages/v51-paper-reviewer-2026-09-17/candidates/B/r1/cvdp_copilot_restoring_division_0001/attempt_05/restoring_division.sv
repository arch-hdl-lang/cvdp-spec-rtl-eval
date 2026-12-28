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

    // Determine iteration count: perform WIDTH iterations for power-of-two
    // widths, otherwise perform WIDTH+1 iterations as required by the
    // specification timing for non-power-of-two widths.
    localparam bit IS_POW2 = (WIDTH > 0) && ((WIDTH & (WIDTH-1)) == 0);
    localparam int ITER = IS_POW2 ? WIDTH : (WIDTH + 1);

    // Internal registers
    reg [WIDTH-1:0] dividend_reg;
    reg [WIDTH-1:0] divisor_reg;
    reg [WIDTH-1:0] rem_reg;
    reg [WIDTH-1:0] quot_reg;

    reg busy;
    integer cnt;

    // temporaries used in the iteration (combinational)
    reg                 next_div_bit;
    reg [WIDTH:0]       rem_shift_b;
    reg [WIDTH:0]       trial_b;
    reg                 qbit_b;
    reg [WIDTH-1:0]     quot_next;
    reg [WIDTH-1:0]     rem_next;

    // Sequential logic with active-low asynchronous reset
    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            dividend_reg <= '0;
            divisor_reg  <= '0;
            rem_reg      <= '0;
            quot_reg     <= '0;
            cnt          <= 0;
            busy         <= 1'b0;
            valid        <= 1'b0;
            quotient     <= '0;
            remainder    <= '0;
        end else begin
            // clear valid by default
            if (valid)
                valid <= 1'b0;

            if (!busy) begin
                if (start) begin
                    // Load inputs and initialize
                    dividend_reg <= dividend;
                    divisor_reg  <= divisor;
                    rem_reg      <= '0;
                    quot_reg     <= '0;
                    cnt          <= 0;
                    busy         <= 1'b1;
                    valid        <= 1'b0;
                end
            end else begin
                // Use combinationally computed next values (see always_comb below)
                rem_reg  <= rem_next;
                quot_reg <= quot_next;

                // increment counter and check for completion
                cnt <= cnt + 1;
                if (cnt + 1 == ITER) begin
                    // finished this iteration, output results
                    busy <= 1'b0;
                    valid <= 1'b1; // valid for one cycle
                    quotient <= quot_next;
                    remainder <= rem_next;
                end
            end
        end
    end

    // Combinational logic for one iteration's next-state calculation.
    // Uses current registered values: rem_reg, quot_reg, dividend_reg, divisor_reg, cnt.
    // Use a compatibility combinational block for Icarus/iverilog
    always @(*) begin
        // default stable values
        next_div_bit = 1'b0;
        rem_shift_b  = { (WIDTH+1){1'b0} };
        trial_b      = { (WIDTH+1){1'b0} };
        rem_next     = rem_reg;
        qbit_b       = 1'b0;
        quot_next    = quot_reg;

        if (busy) begin
            // Only perform an active shift/subtract for the first WIDTH
            // iterations. If ITER == WIDTH+1 we reserve the final cycle
            // for completion/handshake and do not shift further.
            if (cnt < WIDTH) begin
                next_div_bit = dividend_reg[WIDTH-1 - cnt];

                rem_shift_b = {rem_reg, next_div_bit};
                trial_b     = rem_shift_b - {1'b0, divisor_reg};

                if (!trial_b[WIDTH]) begin
                    rem_next = trial_b[WIDTH-1:0];
                    qbit_b   = 1'b1;
                end else begin
                    rem_next = rem_shift_b[WIDTH-1:0];
                    qbit_b   = 1'b0;
                end

                quot_next = {quot_reg[WIDTH-2:0], qbit_b};
            end
        end
    end

endmodule
