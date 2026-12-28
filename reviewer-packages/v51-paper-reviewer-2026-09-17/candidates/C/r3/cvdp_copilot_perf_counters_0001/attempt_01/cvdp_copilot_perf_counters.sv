// ARCH implementation of a parameterizable performance counter with
// software-read-and-clear semantics. Asynchronous active-high reset.
module cvdp_copilot_perf_counters #(
  parameter int CNT_W = 8
) (
  input logic clk,
  input logic reset,
  input logic sw_req_i,
  input logic cpu_trig_i,
  output logic [CNT_W-1:0] p_count_o
);

  logic [CNT_W-1:0] incr;
  logic [CNT_W-1:0] next_count;
  // Clock / async reset (active-high)
  // Inputs
  // software request: when high, expose count on p_count_o
  // event trigger from CPU pipeline
  // Output: combinationally driven to the stored count when sw_req_i is high,
  // otherwise driven to zero.
  // Stored counter register. Asynchronous active-high reset clears to zero.
  logic [CNT_W-1:0] count_r;
  // Combinational output: expose count only while sw_req_i is asserted.
  // This is a purely combinational reflection of the stored count.
  assign p_count_o = sw_req_i ? count_r : 0;
  // Default clock domain for sequential blocks in this module.
  // compute increment and next count as combinational expressions at module scope
  assign incr = cpu_trig_i ? 1 : 0;
  assign next_count = sw_req_i ? cpu_trig_i ? 1 : 0 : CNT_W'(count_r + incr);
  // Sequential update: on each rising edge, update the stored counter with
  // wrap-around arithmetic. If a software read is occurring this edge
  // (sw_req_i asserted), clear the old count; if cpu_trig_i is also high on
  // that same edge, start the new window with count == 1. Otherwise, when no
  // software read, simply increment by cpu_trig_i (modular add).
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      // update stored count (compiler generates reset guard for asynchronous reset)
      count_r <= next_count;
    end
  end

endmodule

