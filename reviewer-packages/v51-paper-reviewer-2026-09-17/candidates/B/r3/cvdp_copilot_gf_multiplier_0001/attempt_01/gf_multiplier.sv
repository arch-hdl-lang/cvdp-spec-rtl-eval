// 4-bit Galois Field Multiplier (GF(2^4)) using irreducible polynomial x^4 + x + 1 (5'b10011)
module gf_multiplier (
    input  logic [3:0] A,
    input  logic [3:0] B,
    output logic [3:0] result
);

    // Internal 4-bit registers for multiplicand and intermediate result (combinational registers)
    reg [3:0] multiplicand_reg;
    reg [3:0] result_reg;
    reg [4:0] shifted; // 5-bit for shift + potential reduction
    integer i;

    // Use traditional combinational sensitivity for compatibility
    always @(*) begin
        // Initialize
        multiplicand_reg = A;
        result_reg       = 4'b0000;

        // Process each bit of multiplier B from LSB to MSB
        for (i = 0; i < 4; i = i + 1) begin
            if (B[i])
                result_reg = result_reg ^ multiplicand_reg;

            // Shift multiplicand left by 1 (5-bit intermediate)
            shifted = {multiplicand_reg, 1'b0};

            // If overflow (MSB of shifted is 1), reduce by the irreducible polynomial 5'b10011
            if (shifted[4])
                shifted = shifted ^ 5'b10011;

            // Keep lower 4 bits as the new multiplicand
            multiplicand_reg = shifted[3:0];
        end
    end

    assign result = result_reg;

endmodule
