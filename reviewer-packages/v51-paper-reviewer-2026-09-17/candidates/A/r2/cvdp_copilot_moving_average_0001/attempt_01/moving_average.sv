//! ---
//! spec_md: doc/specs/moving_average.md
//! tags: [moving_average, dsp, buffer]
//! refs:
//!   - "Problem: moving average of last 8 samples, synchronous reset"
//! ---
//!
//! Moving average of 8 most recent 12-bit unsigned samples. Outputs integer
//! average (sum/8) updated each clock. Buffer and sum clear on synchronous
//! active-high reset.
/// 8-sample moving average for 12-bit unsigned stream.
module moving_average (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] oldest;
  logic [15:0] sum_next;
  logic [15:0] avg_wide;
  logic [11:0] avg;
  //! Maintains an 8-deep circular buffer and a 16-bit running sum. On each
  //! rising clock edge the oldest sample is removed from the sum, the new
  //! sample is added, and the write pointer advances. The output is the
  //! integer average (sum / 8). If fewer than 8 samples have arrived after
  //! reset the buffer contains zeros and the module emits (sum_of_available)/8.
  // 8-entry circular buffer of 12-bit samples, zeroed on reset
  logic [7:0] [11:0] sample_buf;
  // pointer into circular buffer (0..7)
  logic [2:0] ptr;
  // running sum: needs to hold up to 8 * 4095 = 32760 -> use 16 bits
  logic [15:0] sum_r;
  // combinational helpers (declared at module scope)
  assign oldest = sample_buf[ptr];
  assign sum_next = ((16 > 12 ? 16 : 12) > 12 ? (16 > 12 ? 16 : 12) : 12)'(((16 > 12 ? 16 : 12)'(sum_r + data_in)) - oldest);
  assign avg_wide = sum_next >> 3;
  assign avg = 12'(avg_wide);
  always_ff @(posedge clk) begin
    if (reset) begin
      data_out <= 0;
      ptr <= 0;
      for (int __ri0 = 0; __ri0 < 8; __ri0++) begin
        sample_buf[__ri0] <= 0;
      end
      sum_r <= 0;
    end else begin
      // update state
      sample_buf[ptr] <= data_in;
      ptr <= (3 > 1 ? 3 : 1)'(ptr + 1);
      // wraps modulo 8 due to 3-bit width
      sum_r <= sum_next;
      data_out <= avg;
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) int'(ptr) < (8))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

