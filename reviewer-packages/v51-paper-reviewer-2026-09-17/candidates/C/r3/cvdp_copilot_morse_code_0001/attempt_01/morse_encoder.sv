/// Morse encoder
/// Maps 8-bit ASCII (uppercase A-Z and digits 0-9) to a right-aligned
/// 10-bit Morse sequence (dot=0, dash=1) and a 4-bit length. Unsupported
/// inputs produce zero outputs.
module morse_encoder (
  input logic [7:0] ascii_in,
  output logic [9:0] morse_out,
  output logic [3:0] morse_length
);

  always_comb begin
    // default assignments ensure all control paths assign the outputs
    morse_out = 10'd0;
    morse_length = 4'd0;
    if (ascii_in == 8'd65) begin
      morse_out = 10'd1;
      // A: .-
      morse_length = 4'd2;
    end else if (ascii_in == 8'd66) begin
      morse_out = 10'd8;
      // B
      morse_length = 4'd4;
    end else if (ascii_in == 8'd67) begin
      morse_out = 10'd10;
      // C
      morse_length = 4'd4;
    end else if (ascii_in == 8'd68) begin
      morse_out = 10'd4;
      // D
      morse_length = 4'd3;
    end else if (ascii_in == 8'd69) begin
      morse_out = 10'd0;
      // E
      morse_length = 4'd1;
    end else if (ascii_in == 8'd70) begin
      morse_out = 10'd2;
      // F
      morse_length = 4'd4;
    end else if (ascii_in == 8'd71) begin
      morse_out = 10'd6;
      // G
      morse_length = 4'd3;
    end else if (ascii_in == 8'd72) begin
      morse_out = 10'd0;
      // H
      morse_length = 4'd4;
    end else if (ascii_in == 8'd73) begin
      morse_out = 10'd0;
      // I
      morse_length = 4'd2;
    end else if (ascii_in == 8'd74) begin
      morse_out = 10'd7;
      // J
      morse_length = 4'd4;
    end else if (ascii_in == 8'd75) begin
      morse_out = 10'd5;
      // K
      morse_length = 4'd3;
    end else if (ascii_in == 8'd76) begin
      morse_out = 10'd4;
      // L
      morse_length = 4'd4;
    end else if (ascii_in == 8'd77) begin
      morse_out = 10'd3;
      // M
      morse_length = 4'd2;
    end else if (ascii_in == 8'd78) begin
      morse_out = 10'd2;
      // N
      morse_length = 4'd2;
    end else if (ascii_in == 8'd79) begin
      morse_out = 10'd7;
      // O
      morse_length = 4'd3;
    end else if (ascii_in == 8'd80) begin
      morse_out = 10'd6;
      // P
      morse_length = 4'd4;
    end else if (ascii_in == 8'd81) begin
      morse_out = 10'd13;
      // Q
      morse_length = 4'd4;
    end else if (ascii_in == 8'd82) begin
      morse_out = 10'd2;
      // R
      morse_length = 4'd3;
    end else if (ascii_in == 8'd83) begin
      morse_out = 10'd0;
      // S
      morse_length = 4'd3;
    end else if (ascii_in == 8'd84) begin
      morse_out = 10'd1;
      // T
      morse_length = 4'd1;
    end else if (ascii_in == 8'd85) begin
      morse_out = 10'd1;
      // U
      morse_length = 4'd3;
    end else if (ascii_in == 8'd86) begin
      morse_out = 10'd1;
      // V
      morse_length = 4'd4;
    end else if (ascii_in == 8'd87) begin
      morse_out = 10'd3;
      // W
      morse_length = 4'd3;
    end else if (ascii_in == 8'd88) begin
      morse_out = 10'd9;
      // X
      morse_length = 4'd4;
    end else if (ascii_in == 8'd89) begin
      morse_out = 10'd11;
      // Y
      morse_length = 4'd4;
    end else if (ascii_in == 8'd90) begin
      morse_out = 10'd12;
      // Z
      morse_length = 4'd4;
    end else if (ascii_in == 8'd48) begin
      morse_out = 10'd31;
      // 0
      morse_length = 4'd5;
    end else if (ascii_in == 8'd49) begin
      morse_out = 10'd15;
      // 1
      morse_length = 4'd5;
    end else if (ascii_in == 8'd50) begin
      morse_out = 10'd7;
      // 2
      morse_length = 4'd5;
    end else if (ascii_in == 8'd51) begin
      morse_out = 10'd3;
      // 3
      morse_length = 4'd5;
    end else if (ascii_in == 8'd52) begin
      morse_out = 10'd1;
      // 4
      morse_length = 4'd5;
    end else if (ascii_in == 8'd53) begin
      morse_out = 10'd0;
      // 5
      morse_length = 4'd5;
    end else if (ascii_in == 8'd54) begin
      morse_out = 10'd16;
      // 6
      morse_length = 4'd5;
    end else if (ascii_in == 8'd55) begin
      morse_out = 10'd24;
      // 7
      morse_length = 4'd5;
    end else if (ascii_in == 8'd56) begin
      morse_out = 10'd28;
      // 8
      morse_length = 4'd5;
    end else if (ascii_in == 8'd57) begin
      morse_out = 10'd30;
      // 9
      morse_length = 4'd5;
    end
  end

endmodule

