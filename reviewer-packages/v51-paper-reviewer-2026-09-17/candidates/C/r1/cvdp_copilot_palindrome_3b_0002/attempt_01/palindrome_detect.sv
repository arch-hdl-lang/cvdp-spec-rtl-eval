module palindrome_detect #(
  parameter int N = 3,
  localparam int COUNT_W = $clog2(N + 1)
) (
  input logic clk,
  input logic reset,
  input logic bit_stream,
  output logic palindrome_detected
);

  logic [COUNT_W-1:0] N_u;
  // local parameter for the counter width (needs to count up to N)
  // shift register holding the most recent N bits (MSB = oldest)
  logic [N-1:0] shift_r;
  // count of how many bits have been received (saturates at N)
  logic [COUNT_W-1:0] count_r;
  // N as the same typed width as the counter to avoid width-expansion on comparisons
  assign N_u = COUNT_W'(N);
  // shift in new bit each cycle
  // saturating increment until we have N received samples
  // combinational output: valid only once we have at least N bits
  assign palindrome_detected = count_r >= N_u ? shift_r[N - 1] == shift_r[0] : 1'b0;
  always_ff @(posedge clk) begin
    if (reset) begin
      count_r <= 0;
      shift_r <= 0;
    end else begin
      shift_r <= {shift_r[N - 2:0], bit_stream};
      if (count_r < N_u) begin
        count_r <= (COUNT_W > 1 ? COUNT_W : 1)'(count_r + 1);
      end else begin
        count_r <= count_r;
      end
    end
  end

endmodule

