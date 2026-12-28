// caesar_cipher.sv
// Combinational Caesar cipher: shifts alphabetic ASCII by 0-15 (mod 26)
module caesar_cipher(
    input  logic [7:0] input_char,
    input  logic [3:0] key,
    output logic [7:0] output_char
);

// temporaries to avoid inferred latches
logic [7:0] diff8;
logic [7:0] add8;
logic [7:0] res8;

always_comb begin
    // Default: pass through
    output_char = input_char;

    // default values
    diff8 = 8'd0;
    add8  = 8'd0;
    res8  = 8'd0;

    // Uppercase A-Z
    if (input_char >= 8'h41 && input_char <= 8'h5A) begin
        diff8 = input_char - 8'h41;             // 0..25
        add8  = diff8 + {4'b0, key};           // extend key to 8 bits
        res8  = add8 % 8'd26;                  // result fits 8 bits
        output_char = 8'h41 + res8;            // sum fits 8 bits
    end
    // Lowercase a-z
    else if (input_char >= 8'h61 && input_char <= 8'h7A) begin
        diff8 = input_char - 8'h61;
        add8  = diff8 + {4'b0, key};
        res8  = add8 % 8'd26;
        output_char = 8'h61 + res8;
    end
end

endmodule
