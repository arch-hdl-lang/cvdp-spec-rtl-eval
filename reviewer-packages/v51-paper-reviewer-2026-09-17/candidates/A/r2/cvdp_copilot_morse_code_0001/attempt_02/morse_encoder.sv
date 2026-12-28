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
  assign combined = ascii_in == 65 ? 14'd2049 : ascii_in == 66 ? 14'd4104 : ascii_in == 67 ? 14'd4106 : ascii_in == 68 ? 14'd3076 : ascii_in == 69 ? 14'd1024 : ascii_in == 70 ? 14'd4098 : ascii_in == 71 ? 14'd3078 : ascii_in == 72 ? 14'd4096 : ascii_in == 73 ? 14'd2048 : ascii_in == 74 ? 14'd4103 : ascii_in == 75 ? 14'd3077 : ascii_in == 76 ? 14'd4100 : ascii_in == 77 ? 14'd2051 : ascii_in == 78 ? 14'd2050 : ascii_in == 79 ? 14'd3079 : ascii_in == 80 ? 14'd4102 : ascii_in == 81 ? 14'd4109 : ascii_in == 82 ? 14'd3074 : ascii_in == 83 ? 14'd3072 : ascii_in == 84 ? 14'd1025 : ascii_in == 85 ? 14'd3073 : ascii_in == 86 ? 14'd4097 : ascii_in == 87 ? 14'd3075 : ascii_in == 88 ? 14'd4105 : ascii_in == 89 ? 14'd4107 : ascii_in == 90 ? 14'd4108 : ascii_in == 48 ? 14'd5151 : ascii_in == 49 ? 14'd5135 : ascii_in == 50 ? 14'd5127 : ascii_in == 51 ? 14'd5123 : ascii_in == 52 ? 14'd5121 : ascii_in == 53 ? 14'd5120 : ascii_in == 54 ? 14'd5136 : ascii_in == 55 ? 14'd5144 : ascii_in == 56 ? 14'd5148 : ascii_in == 57 ? 14'd5150 : 0;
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

endmodule

