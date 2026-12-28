//! ---
//! spec_md: doc/specs/cvdp_copilot_perf_counters.md
//! tags: [perf_counter, cpu, read-clear]
//! ---
//!
//! Top-level performance counter: accumulates CPU-triggered events and
//! exposes the stored count to software reads. On each rising clock where
//! sw_req_i is asserted the stored count is cleared; if cpu_trig_i is
//! simultaneously asserted that event is counted into the new window.
/// Performance counter that counts cpu_trig_i events modulo 2**CNT_W.
/// While sw_req_i is high p_count_o presents the stored count; on any
/// rising edge with sw_req_i high the stored count is cleared (next
/// counting window may include that cycle's cpu_trig_i).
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
  //! - Asynchronous active-high reset clears the stored count immediately.
  //! - Count increments on rising edge when cpu_trig_i is high, modulo width.
  //! - On a rising edge with sw_req_i high the stored count is cleared; if
  //!   cpu_trig_i is also high on that edge the new stored count becomes 1.
  // Register holding the stored count; async reset to 0.
  logic [CNT_W-1:0] count_r;
  // Present the stored count combinationally during a software request;
  // otherwise drive zero as required by the spec.
  assign p_count_o = sw_req_i ? count_r : 0;
  // Default sequential domain uses the provided clock.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      // On each rising edge: if software read is active, clear the stored
      // count (but include this cycle's trigger if present). Otherwise
      // accumulate triggers modulo width.
      if (sw_req_i) begin
        if (cpu_trig_i) begin
          count_r <= 1;
        end else begin
          count_r <= 0;
        end
      end else if (cpu_trig_i) begin
        count_r <= (CNT_W > 1 ? CNT_W : 1)'(count_r + 1);
      end
    end
  end

endmodule

