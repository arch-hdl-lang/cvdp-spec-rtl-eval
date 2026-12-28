module caesar_cipher (
  input logic [7:0] input_char,
  input logic [3:0] key,
  output logic [7:0] output_char
);

  logic is_upper;
  logic is_lower;
  logic [9:0] pos_upper_raw;
  logic [10:0] sum_upper;
  logic [5:0] wrapped_upper;
  logic [7:0] out_upper;
  logic [9:0] pos_lower_raw;
  logic [10:0] sum_lower;
  logic [5:0] wrapped_lower;
  logic [7:0] out_lower;
  // Detect ranges
  assign is_upper = input_char >= 8'd65 && input_char <= 8'd90;
  // 'A'..'Z'
  assign is_lower = input_char >= 8'd97 && input_char <= 8'd122;
  // 'a'..'z'
  // Uppercase shift computation: ((c - 'A') + key) % 26
  // widen to 9 bits before subtract so the result is 10 bits (no negative path in-range)
  assign pos_upper_raw = 9'($unsigned(input_char)) - 9'($unsigned(8'd65));
  // pos (10 bits) + key (zext to 10) -> 11-bit sum
  assign sum_upper = pos_upper_raw + 10'($unsigned(key));
  assign wrapped_upper = 6'(sum_upper >= 11'd26 ? sum_upper - 11'd26 : sum_upper);
  // base (zext 11) + wrapped (zext 11) -> 12-bit tmp; truncate to 8 for ASCII
  // final ASCII result using wrapping add at 8 bits to avoid extra widening
  assign out_upper = 8'(8'd65 + 8'($unsigned(wrapped_upper)));
  // Lowercase shift computation: ((c - 'a') + key) % 26
  assign pos_lower_raw = 9'($unsigned(input_char)) - 9'($unsigned(8'd97));
  assign sum_lower = pos_lower_raw + 10'($unsigned(key));
  assign wrapped_lower = 6'(sum_lower >= 11'd26 ? sum_lower - 11'd26 : sum_lower);
  assign out_lower = 8'(8'd97 + 8'($unsigned(wrapped_lower)));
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

