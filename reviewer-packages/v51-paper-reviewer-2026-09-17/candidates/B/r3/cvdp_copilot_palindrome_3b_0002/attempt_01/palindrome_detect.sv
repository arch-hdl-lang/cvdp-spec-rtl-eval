module palindrome_detect #(
    parameter int N = 3
) (
    input  logic clk,
    input  logic reset, // synchronous, active high
    input  logic bit_stream,
    output logic palindrome_detected
);

    // shift register holding last N bits, MSB is oldest, LSB is newest
    logic [N-1:0] shift_reg;

    // synchronous reset, shift on rising edge
    always_ff @(posedge clk) begin
        if (reset) begin
            shift_reg <= '0;
        end else begin
            shift_reg <= {shift_reg[N-2:0], bit_stream};
        end
    end

    // function to check palindrome: returns 1 if shift_reg is palindrome
    function automatic bit is_palindrome(input logic [N-1:0] data);
        int i;
        begin
            is_palindrome = 1'b1;
            for (i = 0; i < N/2; i = i + 1) begin
                if (data[i] != data[N-1-i]) begin
                    is_palindrome = 1'b0;
                end
            end
        end
    endfunction

    // combinational output
    assign palindrome_detected = is_palindrome(shift_reg);

endmodule
