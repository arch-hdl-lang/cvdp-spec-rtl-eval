// unpack_one_hot.sv
// Implements unpacking of a 256-bit source into a 512-bit destination
module unpack_one_hot (
    input  logic        sign,
    input  logic        size,
    input  logic [2:0]  one_hot_selector,
    input  logic [255:0] source_reg,
    output logic [511:0] destination_reg
);

    integer i;
    // combinational unpacking
    always_comb begin
        destination_reg = 512'b0;
        case (one_hot_selector)
            3'b001: begin // each 1-bit -> 8-bit lanes, use lower 64 bits of source_reg
                for (i = 0; i < 64; i = i + 1) begin
                    logic bit_in;
                    bit_in = source_reg[i];
                    if (sign)
                        destination_reg[i*8 +: 8] = { {7{bit_in}}, bit_in };
                    else
                        destination_reg[i*8 +: 8] = { 7'b0, bit_in };
                end
            end

            3'b010: begin // each 2-bit -> 8-bit lanes, use lower 128 bits of source_reg
                for (i = 0; i < 64; i = i + 1) begin
                    logic [1:0] two_in;
                    two_in = source_reg[i*2 +: 2];
                    if (sign)
                        destination_reg[i*8 +: 8] = { {6{two_in[1]}}, two_in };
                    else
                        destination_reg[i*8 +: 8] = { 6'b0, two_in };
                end
            end

            3'b100: begin
                if (size) begin // size==1: each 8-bit -> 16-bit lanes, 32 lanes
                    for (i = 0; i < 32; i = i + 1) begin
                        logic [7:0] byte_in;
                        byte_in = source_reg[i*8 +: 8];
                        if (sign)
                            destination_reg[i*16 +: 16] = { {8{byte_in[7]}}, byte_in };
                        else
                            destination_reg[i*16 +: 16] = { 8'b0, byte_in };
                    end
                end else begin // size==0: each 4-bit -> 8-bit lanes, 64 lanes
                    for (i = 0; i < 64; i = i + 1) begin
                        logic [3:0] nibble_in;
                        nibble_in = source_reg[i*4 +: 4];
                        if (sign)
                            destination_reg[i*8 +: 8] = { {4{nibble_in[3]}}, nibble_in };
                        else
                            destination_reg[i*8 +: 8] = { 4'b0, nibble_in };
                    end
                end
            end

            default: begin
                // direct assignment: place source_reg into lower 256 bits of destination
                destination_reg = {256'b0, source_reg};
            end
        endcase
    end

endmodule
