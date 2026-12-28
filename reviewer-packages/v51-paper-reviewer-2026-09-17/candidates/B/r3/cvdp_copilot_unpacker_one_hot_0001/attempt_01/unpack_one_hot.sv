module unpack_one_hot(
    input  logic        sign,
    input  logic        size,
    input  logic [2:0]  one_hot_selector,
    input  logic [255:0] source_reg,
    output logic [511:0] destination_reg
);

    // combinational unpacking
    always_comb begin
        integer i;
        logic inbit;
        logic [1:0] in2;
        logic [3:0] in4;
        logic [7:0] in8;

        destination_reg = '0;

        case (one_hot_selector)
            3'b001: begin
                // each 1-bit -> 8-bit
                for (i = 0; i < 64; i = i + 1) begin
                    inbit = source_reg[i];
                    if (sign)
                        destination_reg[8*i +: 8] = { {7{inbit}}, inbit };
                    else
                        destination_reg[8*i +: 8] = { 7'b0, inbit };
                end
            end

            3'b010: begin
                // each 2-bit -> 8-bit
                for (i = 0; i < 64; i = i + 1) begin
                    in2 = source_reg[2*i +: 2];
                    if (sign)
                        destination_reg[8*i +: 8] = { {6{in2[1]}}, in2 };
                    else
                        destination_reg[8*i +: 8] = { 6'b0, in2 };
                end
            end

            3'b100: begin
                if (size) begin
                    // size == 1: each 8-bit -> 16-bit
                    for (i = 0; i < 32; i = i + 1) begin
                        in8 = source_reg[8*i +: 8];
                        if (sign)
                            destination_reg[16*i +: 16] = { {8{in8[7]}}, in8 };
                        else
                            destination_reg[16*i +: 16] = { 8'b0, in8 };
                    end
                end else begin
                    // size == 0: each 4-bit -> 8-bit
                    for (i = 0; i < 64; i = i + 1) begin
                        in4 = source_reg[4*i +: 4];
                        if (sign)
                            destination_reg[8*i +: 8] = { {4{in4[3]}}, in4 };
                        else
                            destination_reg[8*i +: 8] = { 4'b0, in4 };
                    end
                end
            end

            default: begin
                // default: direct assign source to lower bits of destination
                destination_reg = {256'b0, source_reg};
            end
        endcase
    end

endmodule
