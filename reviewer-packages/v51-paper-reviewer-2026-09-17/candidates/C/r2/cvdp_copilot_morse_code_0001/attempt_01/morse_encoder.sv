module morse_encoder (
  input logic [7:0] ascii_in,
  output logic [9:0] morse_out,
  output logic [3:0] morse_length
);

  // Combinational ASCII-to-Morse encoder (uppercase A-Z, digits 0-9).
  // Dot = 0, Dash = 1. Right-aligned within 10-bit morse_out; morse_length gives valid bit count.
  always_comb begin
    // default: no match → zero outputs
    morse_out = 10'd0;
    morse_length = 0;
    if (ascii_in == 8'd65) begin
      morse_out = 10'd1;
      morse_length = 2;
    end else if (ascii_in == 8'd66) begin
      // A .-
      morse_out = 10'd8;
      morse_length = 4;
    end else if (ascii_in == 8'd67) begin
      // B -...
      morse_out = 10'd10;
      morse_length = 4;
    end else if (ascii_in == 8'd68) begin
      // C -.-.
      morse_out = 10'd4;
      morse_length = 3;
    end else if (ascii_in == 8'd69) begin
      // D -..
      morse_out = 10'd0;
      morse_length = 1;
    end else if (ascii_in == 8'd70) begin
      // E .
      morse_out = 10'd2;
      morse_length = 4;
    end else if (ascii_in == 8'd71) begin
      // F ..-.
      morse_out = 10'd6;
      morse_length = 3;
    end else if (ascii_in == 8'd72) begin
      // G --.
      morse_out = 10'd0;
      morse_length = 4;
    end else if (ascii_in == 8'd73) begin
      // H ....
      morse_out = 10'd0;
      morse_length = 2;
    end else if (ascii_in == 8'd74) begin
      // I ..
      morse_out = 10'd7;
      morse_length = 4;
    end else if (ascii_in == 8'd75) begin
      // J .---
      morse_out = 10'd5;
      morse_length = 3;
    end else if (ascii_in == 8'd76) begin
      // K -.-
      morse_out = 10'd4;
      morse_length = 4;
    end else if (ascii_in == 8'd77) begin
      // L .-..
      morse_out = 10'd3;
      morse_length = 2;
    end else if (ascii_in == 8'd78) begin
      // M --
      morse_out = 10'd2;
      morse_length = 2;
    end else if (ascii_in == 8'd79) begin
      // N -.
      morse_out = 10'd7;
      morse_length = 3;
    end else if (ascii_in == 8'd80) begin
      // O ---
      morse_out = 10'd6;
      morse_length = 4;
    end else if (ascii_in == 8'd81) begin
      // P .--.
      morse_out = 10'd13;
      morse_length = 4;
    end else if (ascii_in == 8'd82) begin
      // Q --.-
      morse_out = 10'd2;
      morse_length = 3;
    end else if (ascii_in == 8'd83) begin
      // R .-.
      morse_out = 10'd0;
      morse_length = 3;
    end else if (ascii_in == 8'd84) begin
      // S ...
      morse_out = 10'd1;
      morse_length = 1;
    end else if (ascii_in == 8'd85) begin
      // T -
      morse_out = 10'd1;
      morse_length = 3;
    end else if (ascii_in == 8'd86) begin
      // U ..-
      morse_out = 10'd1;
      morse_length = 4;
    end else if (ascii_in == 8'd87) begin
      // V ...-
      morse_out = 10'd3;
      morse_length = 3;
    end else if (ascii_in == 8'd88) begin
      // W .--
      morse_out = 10'd9;
      morse_length = 4;
    end else if (ascii_in == 8'd89) begin
      // X -..-
      morse_out = 10'd11;
      morse_length = 4;
    end else if (ascii_in == 8'd90) begin
      // Y -.--
      morse_out = 10'd12;
      morse_length = 4;
    end else if (ascii_in == 8'd48) begin
      // Z --..
      // Digits 0-9
      morse_out = 10'd31;
      morse_length = 5;
    end else if (ascii_in == 8'd49) begin
      // 0 -----
      morse_out = 10'd15;
      morse_length = 5;
    end else if (ascii_in == 8'd50) begin
      // 1 .----
      morse_out = 10'd7;
      morse_length = 5;
    end else if (ascii_in == 8'd51) begin
      // 2 ..---
      morse_out = 10'd3;
      morse_length = 5;
    end else if (ascii_in == 8'd52) begin
      // 3 ...--
      morse_out = 10'd1;
      morse_length = 5;
    end else if (ascii_in == 8'd53) begin
      // 4 ....-
      morse_out = 10'd0;
      morse_length = 5;
    end else if (ascii_in == 8'd54) begin
      // 5 .....
      morse_out = 10'd16;
      morse_length = 5;
    end else if (ascii_in == 8'd55) begin
      // 6 -....
      morse_out = 10'd24;
      morse_length = 5;
    end else if (ascii_in == 8'd56) begin
      // 7 --...
      morse_out = 10'd28;
      morse_length = 5;
    end else if (ascii_in == 8'd57) begin
      // 8 ---..
      morse_out = 10'd30;
      morse_length = 5;
    end
    // 9 ----.
  end

endmodule

