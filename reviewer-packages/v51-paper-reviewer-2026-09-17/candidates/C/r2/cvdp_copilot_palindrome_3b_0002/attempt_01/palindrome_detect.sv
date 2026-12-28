/// Palindrome (3-bit) detector: asserts output when last three bits form XYX
module palindrome_detect #(
  parameter int N = 3,
  localparam int SHIFT_W = N - 1
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  // local width derived from public parameter to avoid unused-parameter warnings
  // registered 1-cycle output pulse when a 3-bit palindrome is observed
  // 2-bit shift register holding the two previous bits: [t-2, t-1]
  logic [SHIFT_W-1:0] shift_r;
  always_ff @(posedge clk) begin
    if (reset) begin
      palindrome_detected <= 0;
      shift_r <= 0;
    end else begin
      // detect: compare the input bit at the current edge (bit_stream)
      // with the bit from two cycles ago (shift_r[1]).
      palindrome_detected <= shift_r[1] == bit_stream;
      // shift in the newest bit: new = {old[0], bit_stream}
      shift_r <= {shift_r[0], bit_stream};
    end
  end

endmodule

