//! ---
//! spec_md: doc/specs/moving_average.md
//! tags: [moving_average, sliding_window, average]
//! ---
//!
//! 8-sample moving average for a 12-bit unsigned input stream.
//!
/// Computes the integer average (sum / 8) of the most recent 8 samples.
/// Maintains an 8-deep circular buffer and a 16-bit running sum.
module moving_average (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] oldest;
  logic [15:0] in_ext;
  logic [15:0] oldest_ext;
  logic [15:0] new_sum;
  logic [11:0] avg;
  //! Circular 8-sample moving average; synchronous reset; output is registered (1-cycle latency).
  // storage
  logic [7:0] [11:0] samples;
  logic [2:0] ptr;
  logic [3:0] count;
  // counts received samples up to 8
  logic [15:0] sum_r;
  // combinational helpers
  assign oldest = samples[ptr];
  assign in_ext = 16'($unsigned(data_in));
  assign oldest_ext = 16'($unsigned(oldest));
  assign new_sum = count < 8 ? 16'(sum_r + in_ext) : 16'((16'(sum_r - oldest_ext)) + in_ext);
  assign avg = 12'(new_sum >> 3);
  always_ff @(posedge clk) begin
    if (reset) begin
      sum_r <= 0;
      samples[0] <= 0;
      samples[1] <= 0;
      samples[2] <= 0;
      samples[3] <= 0;
      samples[4] <= 0;
      samples[5] <= 0;
      samples[6] <= 0;
      samples[7] <= 0;
      ptr <= 0;
      count <= 0;
      data_out <= 0;
    end else begin
      sum_r <= new_sum;
      samples[ptr] <= data_in;
      ptr <= (3 > 1 ? 3 : 1)'(ptr + 1);
      if (count < 8) begin
        count <= (4 > 1 ? 4 : 1)'(count + 1);
      end
      data_out <= avg;
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) ((!(reset)) |-> (int'(ptr) < (8))))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

