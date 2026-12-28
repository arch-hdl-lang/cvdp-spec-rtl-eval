// gf_multiplier.sv
// 4-bit Galois Field multiplier GF(2^4) with irreducible polynomial x^4 + x + 1 (5'b10011)

`default_nettype none
module gf_multiplier(
    input  logic [3:0] A,
    input  logic [3:0] B,
    output logic [3:0] result
);

    // Internal 4-bit registers as requested
    logic [3:0] multiplicand_reg;
    logic [3:0] res_reg;

    // 5-bit temporary for shift + reduction
    logic [4:0] temp5;
    integer i;

    always_comb begin
        multiplicand_reg = A;
        res_reg = 4'b0;

        for (i = 0; i < 4; i = i + 1) begin
            // Conditional XOR into result if current B bit is 1
            if (B[i])
                res_reg = res_reg ^ multiplicand_reg;

            // Shift multiplicand left by 1 into a 5-bit value (carry in bit 4)
            temp5 = {multiplicand_reg, 1'b0};

            // If overflow (bit 4 set), reduce modulo the irreducible polynomial 5'b10011
            if (temp5[4])
                temp5 = temp5 ^ 5'b10011;

            // Save reduced lower 4 bits back into 4-bit multiplicand register
            multiplicand_reg = temp5[3:0];
        end

        result = res_reg;
    end

endmodule
