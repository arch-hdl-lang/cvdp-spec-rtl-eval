//! ---
//! spec_md: doc/specs/cascaded_adder.md
//! tags: [adder, pipeline, combinational]
//! ---
//!
//! Cascaded adder: accepts a flattened vector of N elements and returns their
//! cumulative sum. Two-cycle latency: input register + output register. Async
//! active-low reset (rst_n).
/// Cascaded adder module.
///
/// Registers the input on i_valid, sums the N elements combinationally, and
/// presents the result one cycle later on o_data with o_valid asserted.
module cascaded_adder #(
  parameter int IN_DATA_WIDTH = 16,
  parameter int IN_DATA_NS = 4,
  localparam int OUT_W = IN_DATA_WIDTH + $clog2(IN_DATA_NS)
) (
  input logic clk,
  input logic rst_n,
  input logic i_valid,
  input logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] i_data,
  output logic o_valid,
  output logic [OUT_W-1:0] o_data
);

  function automatic logic [OUT_W-1:0] sum_flat(input logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] flat);
    logic [OUT_W-1:0] result;
    logic [31:0] start;
    logic [IN_DATA_WIDTH-1:0] elem;
    logic [OUT_W-1:0] elem_ext;
    result = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      start = i * IN_DATA_WIDTH;
      elem = flat[start +: IN_DATA_WIDTH];
      elem_ext = OUT_W'($unsigned(elem));
      result = OUT_W'(result + elem_ext);
    end
    sum_flat = result;
  endfunction
  
  // output width sized to hold full sum without overflow
  // registered 1-cycle-latency outputs (reset to 0 on async low reset)
  //! Module-local helper: sum a flattened vector of N elements.
  // runtime part-select: start = i * IN_DATA_WIDTH
  // use wrapping add to keep the accumulator width stable (OUT_W)
  // default asynchronous active-low reset applied to regs declared below
  // stage-1 registers: capture input when i_valid asserted
  logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] input_r;
  logic stage1_valid;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      input_r <= 0;
      o_data <= 0;
      o_valid <= 1'b0;
      stage1_valid <= 1'b0;
    end else begin
      // stage-2: when stage1_valid (old) is true, compute sum of the registered input
      if (stage1_valid) begin
        // sum the previously-registered input; result is scheduled into the output pipe_reg
        o_data <= sum_flat(input_r);
        o_valid <= 1'b1;
      end else begin
        // drive outputs low when no valid input was present in prior stage
        o_valid <= 1'b0;
      end
      // o_data left unchanged when o_valid false (could be assigned 0 if desired)
      // stage-1 capture: latch input when i_valid asserted (sampled this edge)
      if (i_valid) begin
        input_r <= i_data;
      end
      // update stage1_valid for next-cycle use
      stage1_valid <= i_valid;
    end
  end

endmodule

