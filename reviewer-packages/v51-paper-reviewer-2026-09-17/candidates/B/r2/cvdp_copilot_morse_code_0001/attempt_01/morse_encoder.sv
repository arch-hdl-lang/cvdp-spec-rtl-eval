// morse_encoder.sv
// Maps ASCII uppercase letters A-Z and digits 0-9 to Morse code.
// Dot = 0, Dash = 1. Right-aligned into 10-bit morse_out, morse_length gives valid bits.

module morse_encoder (
    input  logic [7:0] ascii_in,
    output logic [9:0] morse_out,
    output logic [3:0] morse_length
);

    // combinational mapping
    always_comb begin
        // default
        morse_out = 10'b0;
        morse_length = 4'd0;
        unique case (ascii_in)
            // Letters A-Z (right-aligned into 10 bits)
            8'h41: begin morse_out = 10'b0000000001; morse_length = 4'd2; end // A: 10'b01
            8'h42: begin morse_out = 10'b0000001000; morse_length = 4'd4; end // B: 10'b1000
            8'h43: begin morse_out = 10'b0000001010; morse_length = 4'd4; end // C: 10'b1010
            8'h44: begin morse_out = 10'b0000000100; morse_length = 4'd3; end // D: 10'b100
            8'h45: begin morse_out = 10'b0000000000; morse_length = 4'd1; end // E: 10'b0
            8'h46: begin morse_out = 10'b0000000010; morse_length = 4'd4; end // F: 10'b0010
            8'h47: begin morse_out = 10'b0000000110; morse_length = 4'd3; end // G: 10'b110
            8'h48: begin morse_out = 10'b0000000000; morse_length = 4'd4; end // H: 10'b0000
            8'h49: begin morse_out = 10'b0000000000; morse_length = 4'd2; end // I: 10'b00
            8'h4A: begin morse_out = 10'b0000000111; morse_length = 4'd4; end // J: 10'b0111
            8'h4B: begin morse_out = 10'b0000000101; morse_length = 4'd3; end // K: 10'b101
            8'h4C: begin morse_out = 10'b0000000100; morse_length = 4'd4; end // L: 10'b0100
            8'h4D: begin morse_out = 10'b0000000011; morse_length = 4'd2; end // M: 10'b11
            8'h4E: begin morse_out = 10'b0000000010; morse_length = 4'd2; end // N: 10'b10
            8'h4F: begin morse_out = 10'b0000000111; morse_length = 4'd3; end // O: 10'b111
            8'h50: begin morse_out = 10'b0000000110; morse_length = 4'd4; end // P: 10'b0110
            8'h51: begin morse_out = 10'b0000001101; morse_length = 4'd4; end // Q: 10'b1101
            8'h52: begin morse_out = 10'b0000000010; morse_length = 4'd3; end // R: 10'b010
            8'h53: begin morse_out = 10'b0000000000; morse_length = 4'd3; end // S: 10'b000
            8'h54: begin morse_out = 10'b0000000001; morse_length = 4'd1; end // T: 10'b1
            8'h55: begin morse_out = 10'b0000000001; morse_length = 4'd3; end // U: 10'b001
            8'h56: begin morse_out = 10'b0000000001; morse_length = 4'd4; end // V: 10'b0001
            8'h57: begin morse_out = 10'b0000000011; morse_length = 4'd3; end // W: 10'b011
            8'h58: begin morse_out = 10'b0000001001; morse_length = 4'd4; end // X: 10'b1001
            8'h59: begin morse_out = 10'b0000001011; morse_length = 4'd4; end // Y: 10'b1011
            8'h5A: begin morse_out = 10'b0000001100; morse_length = 4'd4; end // Z: 10'b1100

            // Digits 0-9 (5-bit codes placed in LSBs)
            8'h30: begin morse_out = 10'b0000011111; morse_length = 4'd5; end // 0: 10'b11111
            8'h31: begin morse_out = 10'b0000001111; morse_length = 4'd5; end // 1: 10'b01111
            8'h32: begin morse_out = 10'b0000000111; morse_length = 4'd5; end // 2: 10'b00111
            8'h33: begin morse_out = 10'b0000000011; morse_length = 4'd5; end // 3: 10'b00011
            8'h34: begin morse_out = 10'b0000000001; morse_length = 4'd5; end // 4: 10'b00001
            8'h35: begin morse_out = 10'b0000000000; morse_length = 4'd5; end // 5: 10'b00000
            8'h36: begin morse_out = 10'b0000100000; morse_length = 4'd5; end // 6: 10'b10000
            8'h37: begin morse_out = 10'b0000110000; morse_length = 4'd5; end // 7: 10'b11000
            8'h38: begin morse_out = 10'b0000111000; morse_length = 4'd5; end // 8: 10'b11100
            8'h39: begin morse_out = 10'b0000111100; morse_length = 4'd5; end // 9: 10'b11110

            default: begin
                morse_out = 10'b0;
                morse_length = 4'd0;
            end
        endcase
    end

endmodule
