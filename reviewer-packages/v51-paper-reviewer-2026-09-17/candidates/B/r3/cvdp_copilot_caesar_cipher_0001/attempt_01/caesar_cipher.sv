// Caesar cipher combinational module
module caesar_cipher (
    input  logic [7:0] input_char,
    input  logic [3:0] key,
    output logic [7:0] output_char
);

// ASCII ranges
localparam logic [7:0] UP_A = 8'd65; // 'A'
localparam logic [7:0] UP_Z = 8'd90; // 'Z'
localparam logic [7:0] LO_A = 8'd97; // 'a'
localparam logic [7:0] LO_Z = 8'd122; // 'z'

logic is_upper;
logic is_lower;
logic [7:0] offset8; // hold difference
logic [7:0] sum8;    // offset + key
logic [7:0] wrapped8; // modulo 26 result (0-25 in low bits)
// no widened temporaries required

always_comb begin
    is_upper = (input_char >= UP_A) && (input_char <= UP_Z);
    is_lower = (input_char >= LO_A) && (input_char <= LO_Z);

    if (is_upper) begin
        offset8 = input_char - UP_A;
    end else if (is_lower) begin
        offset8 = input_char - LO_A;
    end else begin
        offset8 = 8'd0;
    end

    sum8 = offset8 + {4'b0000, key};
    if (sum8 >= 8'd26)
        wrapped8 = sum8 - 8'd26;
    else
        wrapped8 = sum8;

    if (is_upper) begin
        output_char = UP_A + wrapped8;
    end else if (is_lower) begin
        output_char = LO_A + wrapped8;
    end else begin
        output_char = input_char;
    end
end

endmodule
