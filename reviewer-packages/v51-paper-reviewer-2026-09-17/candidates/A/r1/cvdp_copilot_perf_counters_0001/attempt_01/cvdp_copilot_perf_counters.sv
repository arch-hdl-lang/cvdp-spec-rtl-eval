//! ---
//! spec_md: doc/specs/cvdp_copilot_perf_counters.md
//! tags: [perf_counter, software_read, async_reset]
//! ---
//!
//! Performance counter with software-readable snapshot-and-clear semantics.
/// Performance counter: counts cpu_trig_i events, exposes the stored count
/// combinationally on p_count_o while sw_req_i is asserted. On each rising
/// clock edge when sw_req_i is high the stored count is cleared and the new
/// window starts; if cpu_trig_i is also high on that same edge the new
/// stored count becomes 1.
module cvdp_copilot_perf_counters #(
  parameter int CNT_W = 8
) (
  input logic clk,
  input logic reset,
  input logic sw_req_i,
  input logic cpu_trig_i,
  output logic [CNT_W-1:0] p_count_o
);

  /// Stored performance counter register. Asynchronous active-high reset
  /// clears the stored count to zero immediately.
  logic [CNT_W-1:0] count_r;
  /// Combinational output: expose stored count only while software request is
  /// asserted; otherwise drive zeros. The read is performed off-edge (software
  /// samples away from rising clock). This `let` drives the declared output
  /// port combinationally.
  assign p_count_o = sw_req_i ? count_r : 0;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      // Update rule executed on each rising edge. The semantics follow the
      // performance-counter timing contract:
      // - If sw_req_i is asserted at the rising edge, the previous stored value
      //   has been visible off-cycle and is now cleared. The new stored value
      //   becomes 1 if cpu_trig_i is asserted on the same edge, otherwise 0.
      // - If sw_req_i is not asserted, the stored count increments by 1 when
      //   cpu_trig_i is asserted (wrapping modulo 2**CNT_W via +%).
      if (sw_req_i) begin
        // Clear / start-new-window behavior: keep only the simultaneous trigger
        // as the first event of the new window.
        count_r <= cpu_trig_i ? 1 : 0;
      end else if (cpu_trig_i) begin
        count_r <= (CNT_W > 1 ? CNT_W : 1)'(count_r + 1);
      end
    end
  end

endmodule

