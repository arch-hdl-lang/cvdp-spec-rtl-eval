//! ---
//! spec_md: doc/specs/morse_encoder.md
//! tags: [morse, encoder, ascii]
//! refs:
//! ---
//!
//! Combinational ASCII-to-Morse encoder (uppercase A-Z, digits 0-9). Outputs a
//! right-aligned 10-bit morse_out and a 4-bit morse_length indicating valid bits.
/// Combinational ASCII (8-bit) to Morse code encoder.
///
/// Maps uppercase A-Z and digits 0-9 to a right-aligned 10-bit representation
/// where dot = 0, dash = 1. Unknown inputs yield zeros.
module morse_encoder (
  input logic [7:0] ascii_in,
  output logic [9:0] morse_out,
  output logic [3:0] morse_length
);

  logic [13:0] combined;
  //! Combined wire: [13:10]=length, [9:0]=morse bits (right-aligned).
  assign combined = 0;
  // A
  // B
  // C
  // D
  // E
  // F
  // G
  // H
  // I
  // J
  // K
  // L
  // M
  // N
  // O
  // P
  // Q
  // R
  // S
  // T
  // U
  // V
  // W
  // X
  // Y
  // Z
  // 0
  // 1
  // 2
  // 3
  // 4
  // 5
  // 6
  // 7
  // 8
  // 9
  // Split combined into outputs (combinational, immediate)
  assign morse_out = combined[9:0];
  assign morse_length = combined[13:10];
  always_comb begin
    unique case (ascii_in)
      65: begin
        combined = 14'd2049;
      end
      66: begin
        combined = 14'd4104;
      end
      67: begin
        combined = 14'd4106;
      end
      68: begin
        combined = 14'd3076;
      end
      69: begin
        combined = 14'd1024;
      end
      70: begin
        combined = 14'd4098;
      end
      71: begin
        combined = 14'd3078;
      end
      72: begin
        combined = 14'd4096;
      end
      73: begin
        combined = 14'd2048;
      end
      74: begin
        combined = 14'd4103;
      end
      75: begin
        combined = 14'd3077;
      end
      76: begin
        combined = 14'd4100;
      end
      77: begin
        combined = 14'd2051;
      end
      78: begin
        combined = 14'd2050;
      end
      79: begin
        combined = 14'd3079;
      end
      80: begin
        combined = 14'd4102;
      end
      81: begin
        combined = 14'd4109;
      end
      82: begin
        combined = 14'd3074;
      end
      83: begin
        combined = 14'd3072;
      end
      84: begin
        combined = 14'd1025;
      end
      85: begin
        combined = 14'd3073;
      end
      86: begin
        combined = 14'd4097;
      end
      87: begin
        combined = 14'd3075;
      end
      88: begin
        combined = 14'd4105;
      end
      89: begin
        combined = 14'd4107;
      end
      90: begin
        combined = 14'd4108;
      end
      48: begin
        combined = 14'd5151;
      end
      49: begin
        combined = 14'd5135;
      end
      50: begin
        combined = 14'd5127;
      end
      51: begin
        combined = 14'd5123;
      end
      52: begin
        combined = 14'd5121;
      end
      53: begin
        combined = 14'd5120;
      end
      54: begin
        combined = 14'd5136;
      end
      55: begin
        combined = 14'd5144;
      end
      56: begin
        combined = 14'd5148;
      end
      57: begin
        combined = 14'd5150;
      end
      default: begin
        combined = 0;
      end
    endcase
  end

endmodule

