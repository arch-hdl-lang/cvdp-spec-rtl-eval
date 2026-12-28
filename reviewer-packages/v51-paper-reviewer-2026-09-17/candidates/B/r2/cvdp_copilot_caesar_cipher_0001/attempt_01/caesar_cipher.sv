module caesar_cipher (
    input  logic [7:0] input_char,
    input  logic [3:0] key,
    output logic [7:0] output_char
);
    // temporaries (module-scoped to avoid declaring inside procedural block)
    logic [7:0] pos;
    logic [7:0] sum;

    // Combinational Caesar cipher: shift only alphabetic ASCII letters
    always_comb begin
        // Default: unchanged
        output_char = input_char;

        // default temporary values
        pos = 8'd0;
        sum = 8'd0;
        // Uppercase A-Z
        if (input_char >= 8'h41 && input_char <= 8'h5A) begin
            pos = input_char - 8'h41;
            sum = pos + {{4{1'b0}}, key};
            if (sum >= 8'd26)
                output_char = 8'h41 + (sum - 8'd26);
            else
                output_char = 8'h41 + sum;
        end
        // Lowercase a-z
        else if (input_char >= 8'h61 && input_char <= 8'h7A) begin
            pos = input_char - 8'h61;
            sum = pos + {{4{1'b0}}, key};
            if (sum >= 8'd26)
                output_char = 8'h61 + (sum - 8'd26);
            else
                output_char = 8'h61 + sum;
        end
    end

endmodule
