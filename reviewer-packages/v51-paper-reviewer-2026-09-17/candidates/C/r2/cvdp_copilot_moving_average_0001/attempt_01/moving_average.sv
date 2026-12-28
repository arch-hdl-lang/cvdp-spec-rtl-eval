/// moving_average: computes integer moving average of last 8 unsigned 12-bit samples.
/// Design notes:
/// - circular buffer of depth 8 stored in `mem` (Vec<UInt<12>,8>)
/// - running sum maintained in 16 bits (max 8*4095 = 32760 < 2^16)
/// - on each rising clock the oldest sample at ptr is removed and new sample added
/// - when fewer than 8 samples have arrived (after reset) the buffer contains
///   zeros, so output = (sum_of_available_samples) / 8 as required
module moving_average (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] old;
  logic [15:0] old16;
  logic [15:0] in16;
  logic [15:0] next_sum;
  // synchronous active-high reset (name required by spec)
  // registers: buffer, write pointer, and running sum
  logic [7:0] [11:0] mem;
  // circular buffer of 8 samples
  logic [2:0] ptr_r;
  // write pointer [0..7]
  logic [15:0] sum_r;
  // running sum: enough to hold 8 * 12-bit samples
  // combinational helpers
  assign old = mem[ptr_r];
  assign old16 = 16'($unsigned(old));
  assign in16 = 16'($unsigned(data_in));
  // use wrapping ops to keep next_sum width at 16 explicitly
  assign next_sum = 16'((16'(sum_r - old16)) + in16);
  always_ff @(posedge clk) begin
    if (reset) begin
      data_out <= 0;
      for (int __ri0 = 0; __ri0 < 8; __ri0++) begin
        mem[__ri0] <= 0;
      end
      ptr_r <= 0;
      sum_r <= 0;
    end else begin
      // update circular buffer, running sum, and pointer synchronously
      mem[ptr_r] <= data_in;
      sum_r <= next_sum;
      ptr_r <= (3 > 1 ? 3 : 1)'(ptr_r + 1);
      // wraps naturally modulo 8 (3-bit pointer)
      // output the integer average = sum / 8 (right shift by 3)
      // assign to the 1-cycle registered output port
      data_out <= 12'(next_sum >> 3);
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) int'(ptr_r) < (8))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

