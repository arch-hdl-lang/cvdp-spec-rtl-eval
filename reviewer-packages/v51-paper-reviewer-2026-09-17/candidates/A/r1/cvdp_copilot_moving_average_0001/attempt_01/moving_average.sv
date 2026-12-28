//! ---
//! spec_md: doc/specs/moving_average.md
//! tags: [moving_average, sliding_window, average]
//! ---
//!
//! 8-sample moving average for a 12-bit unsigned input stream.
/// 8-sample moving-average module.
///
/// Outputs the integer average (sum / 8) of the most recent 8 samples.
module moving_average #(
  localparam int DEPTH = 8,
  localparam int HEAD_W = $clog2(DEPTH),
  localparam int CNT_W = $clog2(DEPTH + 1),
  localparam int SUM_W = 12 + $clog2(DEPTH)
) (
  input logic clk,
  input logic reset,
  input logic [11:0] data_in,
  output logic [11:0] data_out
);

  logic [11:0] old;
  logic [SUM_W-1:0] next_sum;
  // synchronous reset default for regs
  logic [DEPTH-1:0] [11:0] buffer;
  logic [HEAD_W-1:0] head;
  logic [CNT_W-1:0] count;
  logic [SUM_W-1:0] sum_r;
  // combinational helpers (module scope allowed)
  assign old = buffer[head];
  assign next_sum = ((SUM_W > 12 ? SUM_W : 12) > 12 ? (SUM_W > 12 ? SUM_W : 12) : 12)'(((SUM_W > 12 ? SUM_W : 12)'(sum_r - old)) + data_in);
  always_ff @(posedge clk) begin
    if (reset) begin
      for (int __ri0 = 0; __ri0 < DEPTH; __ri0++) begin
        buffer[__ri0] <= 0;
      end
      count <= 0;
      head <= 0;
      sum_r <= 0;
    end else begin
      if (reset) begin
        // synchronous reset: clear state and output
        sum_r <= 0;
        head <= 0;
        count <= 0;
      end else begin
        // buffer elements inherit reg default reset => 0
        sum_r <= next_sum;
        buffer[head] <= data_in;
        // advance head pointer (wrap at DEPTH)
        if (32'(head) == DEPTH - 1) begin
          head <= 0;
        end else begin
          head <= HEAD_W'(head + 1);
        end
        // increment sample count up to DEPTH
        if (32'(count) == DEPTH) begin
          count <= count;
        end else begin
          count <= CNT_W'(count + 1);
        end
      end
      // output integer average = sum / 8 (shift right by 3)
    end
  end
  always_ff @(posedge clk) begin
    if (reset) begin
      data_out <= 0;
    end else begin
      data_out <= 12'(next_sum >> 3);
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (reset) ((!(reset)) |-> (int'(head) < (DEPTH))))
    else $fatal(1, "BOUNDS VIOLATION: moving_average._auto_bound_vec_0");
  // synopsys translate_on

endmodule

