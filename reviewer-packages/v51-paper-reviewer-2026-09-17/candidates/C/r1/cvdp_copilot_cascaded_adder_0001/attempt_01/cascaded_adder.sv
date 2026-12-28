// cascaded_adder.arch
// ARCH HDL implementation of a cascaded adder with 2-cycle latency.
module cascaded_adder #(
  parameter int IN_DATA_WIDTH = 16,
  parameter int IN_DATA_NS = 4,
  localparam int OUT_W = IN_DATA_WIDTH + $clog2(IN_DATA_NS),
  localparam int TOTAL_W = IN_DATA_WIDTH * IN_DATA_NS
) (
  input logic clk,
  input logic rst_n,
  input logic i_valid,
  input logic [TOTAL_W-1:0] i_data,
  output logic o_valid,
  output logic [OUT_W-1:0] o_data
);

  // derived widths
  // active-low asynchronous reset per spec
  // registered (visible) outputs: one-cycle registered output stage
  // internal pipeline registers
  logic [TOTAL_W-1:0] stage1_data_r;
  logic stage1_valid_r;
  // combinational accum result (wider to avoid overflow)
  logic [OUT_W-1:0] acc_w;
  // default clock for seq blocks
  // register input when i_valid is asserted (first cycle)
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      o_data <= 0;
      o_valid <= 0;
      stage1_data_r <= 0;
      stage1_valid_r <= 1'b0;
    end else begin
      if (i_valid) begin
        stage1_data_r <= i_data;
        stage1_valid_r <= 1'b1;
      end else begin
        // hold valid low when not capturing
        stage1_valid_r <= 1'b0;
      end
      // register outputs: capture the combinational accumulate from stage1
      // o_data@1 and o_valid@1 semantics: assign to the pipe_reg outputs one cycle
      o_data <= acc_w;
      o_valid <= stage1_valid_r;
    end
  end
  // combinational cascaded addition over the registered inputs
  always_comb begin
    // initialize accumulator
    acc_w = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      // extract lane i: start at i*IN_DATA_WIDTH, grow upward
      acc_w = (($bits(acc_w) > $bits(stage1_data_r[i * IN_DATA_WIDTH +: IN_DATA_WIDTH]) ? $bits(acc_w) : $bits(stage1_data_r[i * IN_DATA_WIDTH +: IN_DATA_WIDTH])))'(acc_w + stage1_data_r[i * IN_DATA_WIDTH +: IN_DATA_WIDTH]);
    end
  end

endmodule

