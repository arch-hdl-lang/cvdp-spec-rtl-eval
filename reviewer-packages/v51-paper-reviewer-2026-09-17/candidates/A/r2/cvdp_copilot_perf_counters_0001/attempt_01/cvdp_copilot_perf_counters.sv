//! ---
//! spec_md: doc/specs/cvdp_copilot_perf_counters.md
//! tags: [perf-counter, cpu, software-read]
//! refs: []
//! ---
//!
//! Performance counter: counts cpu_trig_i events and exposes the stored
//! count combinationally on p_count_o while sw_req_i is asserted. A rising
//! clock edge sampled with sw_req_i high clears the stored count and starts a
//! new counting window; if cpu_trig_i is concurrently high the new window
//! retains that single event.
/// Top-level performance counter.
///
/// Accumulates cpu_trig_i events modulo 2**CNT_W. Software reads with
/// sw_req_i: while asserted, p_count_o presents the stored count; on each
/// rising edge where sw_req_i is high the stored count is cleared (next
/// window starts), preserving a simultaneous cpu_trig_i as the first event.
module cvdp_copilot_perf_counters #(
  parameter int CNT_W = 8
) (
  input logic clk,
  input logic reset,
  input logic sw_req_i,
  input logic cpu_trig_i,
  output logic [CNT_W-1:0] p_count_o
);

  //! Implementation notes:
  //! - count_r is an async-reset register that holds the accumulated count.
  //! - p_count_o is combinationally driven by count_r when sw_req_i is asserted;
  //!   otherwise p_count_o is zero.
  logic [CNT_W-1:0] count_r;
  assign p_count_o = sw_req_i ? count_r : 0;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      if (sw_req_i) begin
        // software read: present current count (combinational); at the clock
        // edge clear the stored count, but keep a simultaneous cpu_trig_i as
        // the first event in the new window.
        if (cpu_trig_i) begin
          count_r <= 1;
        end else begin
          count_r <= 0;
        end
      end else if (cpu_trig_i) begin
        // normal counting window: increment modulo width when trigger asserted
        count_r <= (CNT_W > 1 ? CNT_W : 1)'(count_r + 1);
      end else begin
        count_r <= count_r;
      end
    end
  end

endmodule

