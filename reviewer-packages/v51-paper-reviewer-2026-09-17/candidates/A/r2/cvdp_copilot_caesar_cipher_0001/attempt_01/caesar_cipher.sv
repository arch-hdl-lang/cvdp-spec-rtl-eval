//! ---
//! spec_md: doc/specs/caesar_cipher.md
//! tags: [cipher, caesar, ascii]
//! ---
//!
//! Combinational Caesar cipher: shifts ASCII alphabetic characters by a 4-bit key
//! while preserving case; non-alphabetic characters pass through unchanged.
/// Combinational Caesar cipher module.
///
/// Shifts uppercase A-Z and lowercase a-z by `key` modulo 26; other bytes unchanged.
module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [4:0] offset_up5;
  logic [5:0] sum_up6;
  logic [4:0] wrapped_up5;
  logic [7:0] final_up8;
  logic [4:0] offset_lo5;
  logic [5:0] sum_lo6;
  logic [4:0] wrapped_lo5;
  logic [7:0] final_lo8;
  // Detect ranges
  assign is_upper = input_char >= 65 && input_char <= 90;
  assign is_lower = input_char >= 97 && input_char <= 122;
  // Uppercase path: narrow early to bound widths; use wrapping +% to avoid width growth
  assign offset_up5 = 5'(input_char - 65);
  assign sum_up6 = 6'(6'(offset_up5) + 6'(key));
  assign wrapped_up5 = sum_up6 >= 26 ? 5'(sum_up6 - 26) : 5'(sum_up6);
  assign final_up8 = 8'(8'(wrapped_up5) + 65);
  // Lowercase path
  assign offset_lo5 = 5'(input_char - 97);
  assign sum_lo6 = 6'(6'(offset_lo5) + 6'(key));
  assign wrapped_lo5 = sum_lo6 >= 26 ? 5'(sum_lo6 - 26) : 5'(sum_lo6);
  assign final_lo8 = 8'(8'(wrapped_lo5) + 97);
  // Select output: uppercase, then lowercase, else passthrough
  assign output_char = is_upper ? final_up8 : is_lower ? final_lo8 : input_char;

endmodule

