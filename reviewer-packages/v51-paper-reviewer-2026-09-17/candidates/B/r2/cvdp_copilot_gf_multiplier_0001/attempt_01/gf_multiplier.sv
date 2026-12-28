module gf_multiplier (
    input  logic [3:0] A,
    input  logic [3:0] B,
    output logic [3:0] result
);

    // Irreducible polynomial x^4 + x + 1 -> 5'b10011
    localparam logic [4:0] POLY = 5'b10011;

    // Internal registers (module-scope for broader tool compatibility)
    logic [4:0] multiplicand;
    logic [3:0] res_reg;
    integer i;

    // Combinational block using classic Verilog wildcard sensitivity
    always @* begin
        multiplicand = {1'b0, A};
        res_reg = 4'b0;

        for (i = 0; i < 4; i = i + 1) begin
            if (B[i])
                res_reg = res_reg ^ multiplicand[3:0];

            // shift left by 1
            multiplicand = multiplicand << 1;

            // if overflow (bit 4 set), reduce by polynomial
            if (multiplicand[4])
                multiplicand = multiplicand ^ POLY;
        end
    end

    assign result = res_reg;

endmodule
