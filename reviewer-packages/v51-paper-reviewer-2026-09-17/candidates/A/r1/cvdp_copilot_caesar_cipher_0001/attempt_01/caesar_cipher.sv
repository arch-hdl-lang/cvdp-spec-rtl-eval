//! ---
//! spec_md: doc/specs/caesar_cipher.md
//! tags: [cipher, ascii, caesar]
//! refs: []
//! ---
//!
//! Combinational Caesar cipher: shift ASCII letters by a 4-bit key, preserve case,
//! leave non-alphabetic characters unchanged.
/// 8-bit ASCII Caesar cipher (combinational).
///
/// Shifts letters within A-Z or a-z by key modulo 26; non-letters pass through.
module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [5:0] upper_pos6;
  logic [5:0] key6;
  logic [5:0] upper_sum6;
  logic [5:0] upper_wrapped6;
  logic [7:0] upper_out;
  logic [5:0] lower_pos6;
  logic [5:0] lower_sum6;
  logic [5:0] lower_wrapped6;
  logic [7:0] lower_out;
  //! Implements ((c - base + key) % 26) + base for letters; combinational outputs.
  // Detect ranges
  assign is_upper = input_char >= 8'd65 && input_char <= 8'd90;
  assign is_lower = input_char >= 8'd97 && input_char <= 8'd122;
  // Uppercase path
  assign upper_pos6 = 6'(input_char - 8'd65);
  assign key6 = 6'(key);
  assign upper_sum6 = 6'(upper_pos6 + key6);
  assign upper_wrapped6 = upper_sum6 >= 26 ? 6'(upper_sum6 - 26) : 6'(upper_sum6);
  assign upper_out = 8'(8'(upper_wrapped6) + 8'd65);
  // Lowercase path
  assign lower_pos6 = 6'(input_char - 8'd97);
  assign lower_sum6 = 6'(lower_pos6 + key6);
  assign lower_wrapped6 = lower_sum6 >= 26 ? 6'(lower_sum6 - 26) : 6'(lower_sum6);
  assign lower_out = 8'(8'(lower_wrapped6) + 8'd97);
  // Final combinational output
  assign output_char = is_upper ? upper_out : is_lower ? lower_out : input_char;

endmodule

