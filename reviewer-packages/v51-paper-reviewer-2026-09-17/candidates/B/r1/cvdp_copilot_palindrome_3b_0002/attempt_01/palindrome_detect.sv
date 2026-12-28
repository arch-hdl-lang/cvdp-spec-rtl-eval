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
reg palindrome_reg;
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

// Synchronous reset (active high) and registered output
always @(posedge clk) begin
    if (reset) begin
        prev_bits <= '0;
        palindrome_reg <= 1'b0;
    end else begin
        // update stored previous bits for next cycle
        prev_bits <= window[N-1:1];
        palindrome_reg <= pal_next;
    end
end

assign palindrome_detected = palindrome_reg;

endmodule
