module palindrome_detect #( 
parameter N=3
) (
input clk,
input reset,
input bit_stream,
output palindrome_detected
);

// We store N-1 previous bits; with current bit we form N-bit window
reg [N-2:0] prev_bits; // holds older N-1 bits
reg [N-1:0] window;
reg pal_next;
integer i;

// Form current N-bit window (most recent at LSB)
always @* begin
    window = { prev_bits, bit_stream };
end

// Check whether window is a palindrome of length N
always @* begin
    pal_next = 1'b1;
    for (i = 0; i < (N/2); i = i + 1) begin
        if (window[i] != window[N-1-i])
            pal_next = 1'b0;
    end
end

// Synchronous reset (active high) for shift register state only.
// The detection output is produced combinationally from the current
// N-bit window so it reflects the current bit stream without an
// extra clock-cycle delay (the previous implementation registered
// the result which caused a one-cycle skew vs. the test harness).
always @(posedge clk) begin
    if (reset) begin
        prev_bits <= '0;
    end else begin
        // update stored previous bits for next cycle: shift in the
        // newest bit_stream so prev_bits becomes older bits for next
        // window. Using window[N-1:1] was incorrect because window is
        // built from prev_bits and bit_stream; that expression simply
        // echoed prev_bits and failed to capture the new bit.
        prev_bits <= { prev_bits[N-3:0], bit_stream };
    end
end

// Expose combinational detection of the current N-bit window.
assign palindrome_detected = pal_next;

endmodule
