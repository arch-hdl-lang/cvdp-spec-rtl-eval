module palindrome_detect #(
  parameter int N = 3
) (
  input  logic clk,
  input  logic reset, // synchronous, active-high
  input  logic bit_stream,
  output logic palindrome_detected
);

  // Shift register holding the most recent N bits; newest bit is LSB
  logic [N-1:0] shift_reg;

  // Count how many bits have been seen since reset (saturates at N)
  // Use an integer counter (32-bit) to avoid width-expansion/truncation
  // warnings when comparing with the parameter N. This is synthesizable
  // and keeps the logic simple for the small N used here.
  integer count;

  // Update shift register and count synchronously on rising edge
  always @(posedge clk) begin
    if (reset) begin
      shift_reg <= '0;
      count <= '0;
    end else begin
      shift_reg <= {shift_reg[N-2:0], bit_stream};
      if (count < N)
        count <= count + 1;
    end
  end

  // Valid when at least N bits have been received
  logic valid;

  // Drive the combinational output from an always_comb block. Do not use
  // a continuous `assign` to a `logic` output (some simulators treat that as
  // an unresolved driver); use procedural assignment instead.
  always_comb begin
    valid = (count >= N);
    palindrome_detected = valid && (shift_reg[N-1] == shift_reg[0]);
  end

endmodule
