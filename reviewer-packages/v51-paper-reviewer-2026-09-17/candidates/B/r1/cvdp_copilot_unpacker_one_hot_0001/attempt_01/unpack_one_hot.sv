// unpack_one_hot.sv
module unpack_one_hot (
    input  wire        sign,
    input  wire        size,
    input  wire [2:0]  one_hot_selector,
    input  wire [255:0] source_reg,
    output reg  [511:0] destination_reg
);

integer i;

initial destination_reg = 512'b0;

always @* begin
    // default init
    destination_reg = 512'b0;

    case (one_hot_selector)
        3'b001: begin // each 1-bit -> 8-bit
            for (i = 0; i < 64; i = i + 1) begin
                logic bit_in;
                logic [7:0] outb;
                bit_in = source_reg[i];
                if (sign)
                    outb = { {7{bit_in}}, bit_in };
                else
                    outb = { 7'b0, bit_in };
                destination_reg[i*8 +: 8] = outb;
            end
        end

        3'b010: begin // each 2-bit -> 8-bit
            for (i = 0; i < 64; i = i + 1) begin
                logic [1:0] in2;
                logic [7:0] outb;
                in2 = source_reg[i*2 +: 2];
                if (sign)
                    outb = { {6{in2[1]}}, in2 };
                else
                    outb = { 6'b0, in2 };
                destination_reg[i*8 +: 8] = outb;
            end
        end

        3'b100: begin
            if (size) begin // each 8-bit -> 16-bit
                for (i = 0; i < 32; i = i + 1) begin
                    logic [7:0] in8;
                    logic [15:0] out16;
                    in8 = source_reg[i*8 +: 8];
                    if (sign)
                        out16 = { {8{in8[7]}}, in8 };
                    else
                        out16 = { 8'b0, in8 };
                    destination_reg[i*16 +: 16] = out16;
                end
            end else begin // each 4-bit -> 8-bit
                for (i = 0; i < 64; i = i + 1) begin
                    logic [3:0] in4;
                    logic [7:0] outb;
                    in4 = source_reg[i*4 +: 4];
                    if (sign)
                        outb = { {4{in4[3]}}, in4 };
                    else
                        outb = { 4'b0, in4 };
                    destination_reg[i*8 +: 8] = outb;
                end
            end
        end

        default: begin
            // Direct assignment: place source in LSB bits, zero-extend upper bits
            destination_reg = { 256'b0, source_reg };
        end
    endcase
end

endmodule
