//! ---
//! spec_md: doc/specs/caesar_cipher.md
//! tags: [cipher, caesar, ascii]
//! ---
//!
//! Combinational 8-bit ASCII Caesar cipher. Shifts letters in A-Z or a-z by a 4-bit
//! key (0-15) modulo 26; non-alphabetic bytes pass through unchanged.
/// Combinational Caesar cipher module.
///
/// Shifts uppercase A-Z and lowercase a-z by `key` (0-15) using ((c - base + key) % 26) + base.
module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [8:0] pos_upper;
  logic [8:0] sum_upper;
  logic [8:0] mod_upper;
  logic [7:0] out_upper;
  logic [8:0] pos_lower;
  logic [8:0] sum_lower;
  logic [8:0] mod_lower;
  logic [7:0] out_lower;
  // Detect ranges (ASCII codes): 'A'=65 .. 'Z'=90, 'a'=97 .. 'z'=122
  assign is_upper = input_char >= 65 && input_char <= 90;
  assign is_lower = input_char >= 97 && input_char <= 122;
  // Uppercase path: compute position 0..25, add key, reduce mod 26, then add base
  assign pos_upper = $unsigned(input_char) - 65;
  assign sum_upper = 9'(pos_upper + 9'($unsigned(key)));
  assign mod_upper = sum_upper % 26;
  assign out_upper = 8'(mod_upper + 65);
  // Lowercase path
  assign pos_lower = $unsigned(input_char) - 97;
  assign sum_lower = 9'(pos_lower + 9'($unsigned(key)));
  assign mod_lower = sum_lower % 26;
  assign out_lower = 8'(mod_lower + 97);
  // Conditional combinational output assigned directly to the output port
  always_comb begin
    if (is_upper) begin
      output_char = out_upper;
    end else if (is_lower) begin
      output_char = out_lower;
    end else begin
      output_char = input_char;
    end
  end

endmodule

