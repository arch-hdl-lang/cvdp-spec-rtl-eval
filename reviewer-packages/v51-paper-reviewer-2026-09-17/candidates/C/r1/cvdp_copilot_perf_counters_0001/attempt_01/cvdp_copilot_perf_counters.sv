// Performance counters: counts cpu_trig_i events, software-readable via sw_req_i.
// Async active-high reset. Counter width parameterizable (CNT_W).
module cvdp_copilot_perf_counters #(
  parameter int CNT_W = 8
) (
  input logic clk,
  input logic reset,
  input logic sw_req_i,
  input logic cpu_trig_i,
  output logic [CNT_W-1:0] p_count_o
);

  // Ports
  // Stored counter register; asynchronous active-high reset to zero.
  logic [CNT_W-1:0] count_r;
  // Output is combinationally the stored count when sw_req_i is asserted,
  // otherwise zero.
  assign p_count_o = sw_req_i ? count_r : 0;
  // Clocked behavior: on each rising edge, either clear (on sw read) or
  // accumulate the cpu trigger. Clearing happens on edges where sw_req_i
  // is high; the new count after a clear includes the simultaneous
  // cpu_trig_i event (becomes 1) per the spec.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      if (sw_req_i) begin
        // software read: clear the stored count; include current trigger if present
        if (cpu_trig_i) begin
          count_r <= 1;
        end else begin
          count_r <= 0;
        end
      end else if (cpu_trig_i) begin
        // normal counting: increment on trigger (wrapping)
        count_r <= (CNT_W > 1 ? CNT_W : 1)'(count_r + 1);
      end else begin
        count_r <= count_r;
      end
    end
  end

endmodule

