/// moving_average.arch
/// ARCH HDL implementation of a 12-bit, 8-sample moving average.
/// Computes integer average = floor(sum(last 8 samples) / 8).
module moving_average (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] oldest;
  logic [15:0] sum_add;
  logic [15:0] sum_next_calc;
  // Internal circular buffer of 8 12-bit samples
  logic [7:0] [11:0] buffer;
  // Write pointer into buffer (wraps mod 8)
  logic [2:0] ptr;
  // Number of valid samples seen since reset (saturates at 8)
  logic [3:0] sample_cnt;
  // Accumulator must hold up to 8 * 4095 = 32760 -> 16 bits
  logic [15:0] sum;
  // Combinational access to the oldest value at the write pointer
  assign oldest = buffer[ptr];
  // Combinational helpers: compute next sum (combinationally derived from
  // current sum, incoming sample, and the oldest buffered sample).
  assign sum_add = 16'(sum + 16'($unsigned(data_in)));
  assign sum_next_calc = 16'(sum_add - 16'($unsigned(oldest)));
  // Output is integer average: sum / 8 == sum >> 3
  assign data_out = 12'(sum >> 3);
  always_ff @(posedge clk) begin
    if (reset) begin
      for (int __ri0 = 0; __ri0 < 8; __ri0++) begin
        buffer[__ri0] <= 0;
      end
      ptr <= 0;
      sample_cnt <= 0;
      sum <= 0;
    end else begin
      // Update sum: add new sample, remove oldest (wrap arithmetic in 16 bits)
      sum <= sum_next_calc;
      // Write new sample into circular buffer
      buffer[ptr] <= data_in;
      // Advance pointer (wraps naturally with +%)
      ptr <= (3 > 1 ? 3 : 1)'(ptr + 1);
      // Increment sample count until it saturates at 8
      if (sample_cnt < 8) begin
        sample_cnt <= (4 > 1 ? 4 : 1)'(sample_cnt + 1);
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) int'(ptr) < (8))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

