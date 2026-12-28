// caesar_cipher.arch
// Combinational Caesar cipher: shifts alphabetic ASCII characters by a 4-bit key.
// Uppercase (A-Z) and lowercase (a-z) are shifted within their ranges and wrap
// modulo 26. Non-alphabetic characters pass through unchanged.
module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [5:0] idx_upper;
  logic [5:0] idx_lower;
  logic [5:0] index;
  logic [5:0] key6;
  logic [5:0] sum;
  logic [5:0] shifted;
  logic [7:0] out_upper;
  logic [7:0] out_lower;
  logic [7:0] out_char;
  // Detect ranges
  assign is_upper = input_char >= 8'd65 && input_char <= 8'd90;
  assign is_lower = input_char >= 8'd97 && input_char <= 8'd122;
  // Per-case zero-based index into alphabet (0..25). Use 6 bits to hold sums up to 40.
  assign idx_upper = 6'(input_char - 8'd65);
  assign idx_lower = 6'(input_char - 8'd97);
  assign index = is_upper ? idx_upper : is_lower ? idx_lower : 6'd0;
  // Extend key to same width and perform wrapping addition; then reduce modulo 26 by conditional subtract.
  assign key6 = 6'(key);
  assign sum = 6'(index + key6);
  assign shifted = sum >= 6'd26 ? 6'(sum - 6'd26) : sum;
  // Reconstruct ASCII output for alphabetic or pass through unchanged.
  assign out_upper = 8'(8'd65 + 8'(shifted));
  assign out_lower = 8'(8'd97 + 8'(shifted));
  assign out_char = is_upper ? out_upper : is_lower ? out_lower : input_char;
  // Drive output port combinationally
  assign output_char = out_char;

endmodule

