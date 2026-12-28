//! ---
//! spec_md: doc/specs/morse_encoder.md
//! tags: [morse, encoder, ascii]
//! ---
//!
//! Combinational ASCII-to-Morse encoder. Maps uppercase ASCII letters A-Z and digits 0-9
//! to a right-aligned 10-bit Morse code word (dot=0, dash=1) and a 4-bit length.
/// Combinational ASCII-to-Morse encoder (uppercase A-Z, digits 0-9).
///
/// Produces morse_out (10-bit, right-aligned) and morse_length (4-bit). Unknown inputs -> zeros.
module morse_encoder (
  input logic [7:0] ascii_in,
  output logic [9:0] morse_out,
  output logic [3:0] morse_length
);

  //! Mapping is case-sensitive (uppercase only). Outputs update combinationally.
  always_comb begin
    // Letters A-Z
    if (ascii_in == 8'd65) begin
      // A: .-
      morse_out = 10'd1;
      morse_length = 4'd2;
    end else if (ascii_in == 8'd66) begin
      // B: -...
      morse_out = 10'd8;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd67) begin
      // C: -.-.
      morse_out = 10'd10;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd68) begin
      // D: -..
      morse_out = 10'd4;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd69) begin
      // E: .
      morse_out = 10'd0;
      morse_length = 4'd1;
    end else if (ascii_in == 8'd70) begin
      // F: ..-.
      morse_out = 10'd2;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd71) begin
      // G: --.
      morse_out = 10'd6;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd72) begin
      // H: ....
      morse_out = 10'd0;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd73) begin
      // I: ..
      morse_out = 10'd0;
      morse_length = 4'd2;
    end else if (ascii_in == 8'd74) begin
      // J: .---
      morse_out = 10'd7;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd75) begin
      // K: -.-
      morse_out = 10'd5;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd76) begin
      // L: .-..
      morse_out = 10'd4;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd77) begin
      // M: --
      morse_out = 10'd3;
      morse_length = 4'd2;
    end else if (ascii_in == 8'd78) begin
      // N: -.
      morse_out = 10'd2;
      morse_length = 4'd2;
    end else if (ascii_in == 8'd79) begin
      // O: ---
      morse_out = 10'd7;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd80) begin
      // P: .--.
      morse_out = 10'd6;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd81) begin
      // Q: --.-
      morse_out = 10'd13;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd82) begin
      // R: .-.
      morse_out = 10'd2;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd83) begin
      // S: ...
      morse_out = 10'd0;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd84) begin
      // T: -
      morse_out = 10'd1;
      morse_length = 4'd1;
    end else if (ascii_in == 8'd85) begin
      // U: ..-
      morse_out = 10'd1;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd86) begin
      // V: ...-
      morse_out = 10'd1;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd87) begin
      // W: .--
      morse_out = 10'd3;
      morse_length = 4'd3;
    end else if (ascii_in == 8'd88) begin
      // X: -..-
      morse_out = 10'd9;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd89) begin
      // Y: -.--
      morse_out = 10'd11;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd90) begin
      // Z: --..
      morse_out = 10'd12;
      morse_length = 4'd4;
    end else if (ascii_in == 8'd48) begin
      // Digits 0-9
      // 0: -----
      morse_out = 10'd31;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd49) begin
      // 1: .----
      morse_out = 10'd15;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd50) begin
      // 2: ..---
      morse_out = 10'd7;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd51) begin
      // 3: ...--
      morse_out = 10'd3;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd52) begin
      // 4: ....-
      morse_out = 10'd1;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd53) begin
      // 5: .....
      morse_out = 10'd0;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd54) begin
      // 6: -....
      morse_out = 10'd32;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd55) begin
      // 7: --...
      morse_out = 10'd96;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd56) begin
      // 8: ---..
      morse_out = 10'd112;
      morse_length = 4'd5;
    end else if (ascii_in == 8'd57) begin
      // 9: ----.
      morse_out = 10'd30;
      morse_length = 4'd5;
    end else begin
      morse_out = 10'd0;
      morse_length = 4'd0;
    end
  end

endmodule

