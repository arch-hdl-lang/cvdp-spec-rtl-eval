module restoring_division #(
    parameter int WIDTH = 6
)(
    input  logic clk,
    input  logic rst, // active-low asynchronous reset
    input  logic start,
    input  logic [WIDTH-1:0] dividend,
    input  logic [WIDTH-1:0] divisor,
    output logic [WIDTH-1:0] quotient,
    output logic [WIDTH-1:0] remainder,
    output logic valid
);

    // Determine iteration count: perform exactly WIDTH algorithm iterations.
    localparam int ITER = WIDTH;
    // Internal registers
    logic [WIDTH-1:0] rem_reg; // remainder register (WIDTH bits)
    logic [WIDTH-1:0] quot_reg;
    logic [WIDTH-1:0] divd_shift;
    logic [WIDTH-1:0] divr_reg;
    logic busy;
    logic finishing;
    // Use an int for count to avoid width-expansion warnings in comparisons
    int unsigned count;
    logic valid_reg;

    assign quotient = quot_reg;
    assign remainder = rem_reg;
    assign valid = valid_reg;

    // Asynchronous active-low reset
    always_ff @(posedge clk or negedge rst) begin
        if (!rst) begin
            rem_reg    <= '0;
            quot_reg   <= '0;
            divd_shift <= '0;
            divr_reg   <= '0;
            busy       <= 1'b0;
            finishing  <= 1'b0;
            count      <= '0;
            valid_reg  <= 1'b0;
        end else begin
            // Default: clear valid after one cycle
            if (valid_reg)
                valid_reg <= 1'b0;

            // If we finished last cycle, produce the valid pulse now and
            // move to idle.
            if (finishing) begin
                busy <= 1'b0;
                valid_reg <= 1'b1;
                finishing <= 1'b0;
            end else if (!busy) begin
                // Idle: accept start
                if (start) begin
                    // Initialize for new division
                    divd_shift <= dividend;
                    divr_reg   <= divisor;
                    rem_reg    <= '0;
                    quot_reg   <= '0;
                    count      <= '0;
                    busy       <= 1'b1;
                    valid_reg  <= 1'b0;
                    finishing   <= 1'b0;
                end
            end else begin
                // Busy: perform one iteration per clock
                logic next_bit;
                logic [WIDTH:0] rem_ext;
                logic [WIDTH:0] sub;
                logic qbit;

                next_bit = divd_shift[WIDTH-1];
                // shift dividend left by 1 (MSB consumed)
                divd_shift <= {divd_shift[WIDTH-2:0], 1'b0};

                // form extended remainder (WIDTH+1 bits): {rem_reg, next_bit}
                rem_ext = {rem_reg, next_bit};
                // subtract divisor (zero-extended to WIDTH+1)
                sub = rem_ext - {1'b0, divr_reg};

                if (sub[WIDTH] == 1'b0) begin
                    // non-negative: accept subtraction
                    qbit = 1'b1;
                    rem_reg <= sub[WIDTH-1:0];
                end else begin
                    // negative: restore
                    qbit = 1'b0;
                    rem_reg <= rem_ext[WIDTH-1:0];
                end

                // store quotient bit if within WIDTH iterations
                if (count < WIDTH) begin
                    // set bit at position WIDTH-1-count
                    quot_reg[WIDTH-1-count] <= qbit;
                end

                // increment count and possibly schedule finish
                if (count == (ITER - 1)) begin
                    // last iteration -> schedule valid next cycle
                    finishing <= 1'b1;
                    count <= count + 1'b1;
                end else begin
                    count <= count + 1'b1;
                end
            end
        end
    end

endmodule
