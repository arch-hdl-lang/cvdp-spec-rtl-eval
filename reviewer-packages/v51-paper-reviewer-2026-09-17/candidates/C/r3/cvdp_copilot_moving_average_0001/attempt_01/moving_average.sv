/// moving_average.arch
/// ARCH HDL implementation: moving average over the last 8 unsigned 12-bit samples.
/// - Synchronous design, clocked on rising edge of `clk`, synchronous active-high `reset`.
/// - Maintains a circular buffer of depth 8, a running 16-bit sum, and a 3-bit write pointer.
/// - On every clock: subtract oldest sample, add new sample, store new sample, advance pointer.
/// - Output is integer average = sum / 8 (right shift by 3). During the first 0..7 cycles
///   after reset the buffer contains zeros, so the output equals (sum_of_available_samples)/8
///   as required by the specification.
module moving_average (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] oldest;
  // Storage: circular buffer of 8 entries, 12 bits each
  logic [7:0] [11:0] buffer;
  // Running sum: needs to hold up to 8 * 4095 = 32760 → 16 bits is safe
  logic [15:0] sum_r;
  // Write pointer (3 bits to index 0..7)
  logic [2:0] ptr;
  // Combinational view of the oldest value at the current pointer
  assign oldest = buffer[ptr];
  // Update running sum: add new sample, subtract the oldest stored sample
  // Overwrite oldest entry with the new input
  // Advance pointer modulo 8
  // Output: integer average = sum / 8 (right shift by 3). Truncate to 12 bits.
  assign data_out = 12'(sum_r >> 3);
  always_ff @(posedge clk) begin
    if (reset) begin
      for (int __ri0 = 0; __ri0 < 8; __ri0++) begin
        buffer[__ri0] <= 0;
      end
      ptr <= 0;
      sum_r <= 0;
    end else begin
      sum_r <= ((16 > 12 ? 16 : 12) > 12 ? (16 > 12 ? 16 : 12) : 12)'(((16 > 12 ? 16 : 12)'(sum_r + data_in)) - oldest);
      buffer[ptr] <= data_in;
      ptr <= (3 > 1 ? 3 : 1)'(ptr + 1);
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) int'(ptr) < (8))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

