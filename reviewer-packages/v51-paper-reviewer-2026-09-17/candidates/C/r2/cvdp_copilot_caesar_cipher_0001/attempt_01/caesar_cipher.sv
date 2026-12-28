// caesar_cipher.arch
// Combinational Caesar cipher: shifts ASCII letters by a 4-bit key within A-Z or a-z ranges.
// Non-alphabetic characters pass through unchanged.
module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [8:0] upper_base_u9;
  logic [4:0] upper_pos_u5;
  logic [4:0] key_u5;
  logic [6:0] upper_sum_u7;
  logic [4:0] upper_wrapped_u5;
  logic [7:0] upper_out_u8;
  logic [8:0] lower_base_u9;
  logic [4:0] lower_pos_u5;
  logic [6:0] lower_sum_u7;
  logic [4:0] lower_wrapped_u5;
  logic [7:0] lower_out_u8;
  // Detect ranges
  assign is_upper = input_char >= 65 && input_char <= 90;
  // 'A'..'Z'
  assign is_lower = input_char >= 97 && input_char <= 122;
  // 'a'..'z'
  // Uppercase path
  assign upper_base_u9 = input_char - 65;
  // widen result to avoid inference errors
  assign upper_pos_u5 = upper_base_u9[4:0];
  assign key_u5 = 5'(key);
  assign upper_sum_u7 = 6'(upper_pos_u5) + 6'(key_u5);
  // max 40 fits in 7 bits
  logic [8-1:0] arch_idx_base_0;
  assign arch_idx_base_0 = upper_sum_u7 - 26;
  assign upper_wrapped_u5 = upper_sum_u7 >= 26 ? arch_idx_base_0[4:0] : upper_sum_u7[4:0];
  assign upper_out_u8 = 8'(8'(upper_wrapped_u5) + 65);
  // Lowercase path
  assign lower_base_u9 = input_char - 97;
  assign lower_pos_u5 = lower_base_u9[4:0];
  assign lower_sum_u7 = 6'(lower_pos_u5) + 6'(key_u5);
  logic [8-1:0] arch_idx_base_1;
  assign arch_idx_base_1 = lower_sum_u7 - 26;
  assign lower_wrapped_u5 = lower_sum_u7 >= 26 ? arch_idx_base_1[4:0] : lower_sum_u7[4:0];
  assign lower_out_u8 = 8'(8'(lower_wrapped_u5) + 97);
  // Final combinational assignment: preserve non-alpha characters
  assign output_char = is_upper ? upper_out_u8 : is_lower ? lower_out_u8 : input_char;

endmodule

