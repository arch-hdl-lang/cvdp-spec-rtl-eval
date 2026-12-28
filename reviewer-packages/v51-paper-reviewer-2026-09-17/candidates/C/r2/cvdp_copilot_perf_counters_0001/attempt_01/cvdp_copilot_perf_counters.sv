module cvdp_copilot_perf_counters #(
  parameter int CNT_W = 8
) (
  input logic clk,
  input logic reset,
  input logic sw_req_i,
  input logic cpu_trig_i,
  output logic [CNT_W-1:0] p_count_o
);

  logic [CNT_W-1:0] inc;
  // Parameterizable performance counter with software-readable latch-and-clear
  // Ports
  // Stored counter (asynchronous active-high reset)
  logic [CNT_W-1:0] count_r;
  // Combinational read-side: expose count only while software requests it;
  // otherwise drive zero (visible between clock edges as required).
  // Small typed combinational helper to ensure arithmetic widths match
  assign inc = cpu_trig_i ? 1 : 0;
  assign p_count_o = sw_req_i ? count_r : 0;
  // Default clock for sequential region
  // Sequential update: on every rising edge, either clear (on sw read)
  // or accumulate a wrapping increment when cpu_trig_i is asserted.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
    end else begin
      if (sw_req_i) begin
        // Software is reading: present count this cycle (via comb) and
        // reset the stored counter for the next window. If a trigger
        // arrives concurrently, start the new window at 1.
        count_r <= inc;
      end else begin
        // No software read: accumulate events modulo 2**CNT_W.
        count_r <= CNT_W'(count_r + inc);
      end
    end
  end

endmodule

