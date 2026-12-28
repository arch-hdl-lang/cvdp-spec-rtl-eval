//! ---
//! spec_md: doc/specs/morse_encoder.md
//! tags: [morse, encoder, ascii]
//! ---
//!
//! Combinational ASCII-to-Morse encoder. Maps uppercase A-Z and digits 0-9
//! to a right-aligned 10-bit representation where dot=0 and dash=1. Unknown
//! inputs produce zero outputs. Immediate combinational update on ascii_in.
/// Combinational Morse encoder: ascii_in -> morse_out (10-bit, right-aligned)
module morse_encoder (
  input logic [7:0] ascii_in,
  output logic [9:0] morse_out,
  output logic [3:0] morse_length
);

  //! Handles uppercase A-Z (0x41-0x5A) and digits 0-9 (0x30-0x39). Right-aligned
  //! binary where LSB is the last symbol in the Morse sequence; morse_length
  //! indicates how many LSBs are valid.
  always_comb begin
    // Assign morse_out based on ascii_in
    unique case (ascii_in)
      8'd65: begin
        morse_out = 10'd1;
      end
      8'd66: begin
        // A: .- (01)
        morse_out = 10'd8;
      end
      8'd67: begin
        // B: -... (1000)
        morse_out = 10'd10;
      end
      8'd68: begin
        // C: -.-. (1010)
        morse_out = 10'd4;
      end
      8'd69: begin
        // D: -.. (100)
        morse_out = 10'd0;
      end
      8'd70: begin
        // E: . (0)
        morse_out = 10'd2;
      end
      8'd71: begin
        // F: ..-. (0010)
        morse_out = 10'd6;
      end
      8'd72: begin
        // G: --. (110)
        morse_out = 10'd0;
      end
      8'd73: begin
        // H: .... (0000)
        morse_out = 10'd0;
      end
      8'd74: begin
        // I: .. (00)
        morse_out = 10'd7;
      end
      8'd75: begin
        // J: .--- (0111)
        morse_out = 10'd5;
      end
      8'd76: begin
        // K: -.- (101)
        morse_out = 10'd4;
      end
      8'd77: begin
        // L: .-.. (0100)
        morse_out = 10'd3;
      end
      8'd78: begin
        // M: -- (11)
        morse_out = 10'd2;
      end
      8'd79: begin
        // N: -. (10)
        morse_out = 10'd7;
      end
      8'd80: begin
        // O: --- (111)
        morse_out = 10'd6;
      end
      8'd81: begin
        // P: .--. (0110)
        morse_out = 10'd13;
      end
      8'd82: begin
        // Q: --.- (1101)
        morse_out = 10'd2;
      end
      8'd83: begin
        // R: .-. (010)
        morse_out = 10'd0;
      end
      8'd84: begin
        // S: ... (000)
        morse_out = 10'd1;
      end
      8'd85: begin
        // T: - (1)
        morse_out = 10'd1;
      end
      8'd86: begin
        // U: ..- (001)
        morse_out = 10'd1;
      end
      8'd87: begin
        // V: ...- (0001)
        morse_out = 10'd3;
      end
      8'd88: begin
        // W: .-- (011)
        morse_out = 10'd9;
      end
      8'd89: begin
        // X: -..- (1001)
        morse_out = 10'd11;
      end
      8'd90: begin
        // Y: -.-- (1011)
        morse_out = 10'd12;
      end
      8'd48: begin
        // Z: --.. (1100)
        morse_out = 10'd31;
      end
      8'd49: begin
        // 0: ----- (11111)
        morse_out = 10'd15;
      end
      8'd50: begin
        // 1: .---- (01111)
        morse_out = 10'd7;
      end
      8'd51: begin
        // 2: ..--- (00111)
        morse_out = 10'd3;
      end
      8'd52: begin
        // 3: ...-- (00011)
        morse_out = 10'd1;
      end
      8'd53: begin
        // 4: ....- (00001)
        morse_out = 10'd0;
      end
      8'd54: begin
        // 5: ..... (00000)
        morse_out = 10'd16;
      end
      8'd55: begin
        // 6: -.... (10000)
        morse_out = 10'd24;
      end
      8'd56: begin
        // 7: --... (11000)
        morse_out = 10'd28;
      end
      8'd57: begin
        // 8: ---.. (11100)
        morse_out = 10'd30;
      end
      default: begin
        // 9: ----. (11110)
        morse_out = 10'd0;
      end
    endcase
    // Assign morse_length based on ascii_in
    unique case (ascii_in)
      8'd65: begin
        morse_length = 2;
      end
      8'd66: begin
        // A
        morse_length = 4;
      end
      8'd67: begin
        // B
        morse_length = 4;
      end
      8'd68: begin
        // C
        morse_length = 3;
      end
      8'd69: begin
        // D
        morse_length = 1;
      end
      8'd70: begin
        // E
        morse_length = 4;
      end
      8'd71: begin
        // F
        morse_length = 3;
      end
      8'd72: begin
        // G
        morse_length = 4;
      end
      8'd73: begin
        // H
        morse_length = 2;
      end
      8'd74: begin
        // I
        morse_length = 4;
      end
      8'd75: begin
        // J
        morse_length = 3;
      end
      8'd76: begin
        // K
        morse_length = 4;
      end
      8'd77: begin
        // L
        morse_length = 2;
      end
      8'd78: begin
        // M
        morse_length = 2;
      end
      8'd79: begin
        // N
        morse_length = 3;
      end
      8'd80: begin
        // O
        morse_length = 4;
      end
      8'd81: begin
        // P
        morse_length = 4;
      end
      8'd82: begin
        // Q
        morse_length = 3;
      end
      8'd83: begin
        // R
        morse_length = 3;
      end
      8'd84: begin
        // S
        morse_length = 1;
      end
      8'd85: begin
        // T
        morse_length = 3;
      end
      8'd86: begin
        // U
        morse_length = 4;
      end
      8'd87: begin
        // V
        morse_length = 3;
      end
      8'd88: begin
        // W
        morse_length = 4;
      end
      8'd89: begin
        // X
        morse_length = 4;
      end
      8'd90: begin
        // Y
        morse_length = 4;
      end
      8'd48: begin
        // Z
        morse_length = 5;
      end
      8'd49: begin
        // 0
        morse_length = 5;
      end
      8'd50: begin
        // 1
        morse_length = 5;
      end
      8'd51: begin
        // 2
        morse_length = 5;
      end
      8'd52: begin
        // 3
        morse_length = 5;
      end
      8'd53: begin
        // 4
        morse_length = 5;
      end
      8'd54: begin
        // 5
        morse_length = 5;
      end
      8'd55: begin
        // 6
        morse_length = 5;
      end
      8'd56: begin
        // 7
        morse_length = 5;
      end
      8'd57: begin
        // 8
        morse_length = 5;
      end
      default: begin
        // 9
        morse_length = 0;
      end
    endcase
  end

endmodule

