module palindrome_detect #(
    parameter N = 3
) (
    input  logic        clk,
    input  logic        reset,
    input  logic        bit_stream,
    output logic        palindrome_detected
);

    // Registered shift register holding the last N bits.
    // shift_reg[N-1] is the oldest, shift_reg[0] is the newest.
    logic [N-1:0] shift_reg;
    logic [N-1:0] next_shift;
    logic         pal_next;
    integer       i;

    // Compute next shift value combinationally from current register
    // and the incoming bit so the palindrome check can use the
    // post-shift window within the same clock cycle.
    always_comb begin
        // build a N-bit next shift by concatenating the current N-bit
        // register with the incoming bit and taking the lower N bits.
        // Build next_shift by shifting the register left and inserting
        // the new bit at LSB. This expression references all bits of
        // shift_reg in a synthesis-friendly way and avoids lint about
        // unused MSB bits.
        next_shift = (shift_reg << 1) | {{(N-1){1'b0}}, bit_stream};
        pal_next   = 1'b1;
        for (i = 0; i < (N/2); i = i + 1) begin
            if (next_shift[i] != next_shift[N-1-i])
                pal_next = 1'b0;
        end
    end

    // Synchronous reset (active high) and update registers on clock.
    // Reset clears the shift register and the output.
    always_ff @(posedge clk) begin
        if (reset) begin
            shift_reg           <= '0;
            palindrome_detected <= 1'b0;
        end else begin
            shift_reg           <= next_shift;
            palindrome_detected <= pal_next;
        end
    end

endmodule
