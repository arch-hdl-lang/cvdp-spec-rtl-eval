/// Cascaded adder: captures a flattened vector of N input elements (each W bits)
/// on i_valid, computes their cumulative sum via a combinational cascaded adder,
/// and presents the result two cycles after the input capture. Async active-low
/// reset `rst_n` clears outputs and internal registers.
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

  // output width large enough to hold full sum without overflow
  // flattened input: lane 0 at LSB..LSB+W-1, lane 1 next, etc.
  // Registered outputs: visible on rising edge (1-cycle pipe_reg). Combined with
  // the input-register stage gives total 2-cycle latency.
  // First-stage registers: latch inputs when i_valid is asserted.
  logic lat_valid_r;
  logic [IN_DATA_NS-1:0] [IN_DATA_WIDTH-1:0] data_r;
  // Combinational cascaded adder over the registered elements. Accumulator
  // width is OUT_W to avoid overflow.
  logic [OUT_W-1:0] acc_w;
  always_comb begin
    acc_w = 0;
    // loop must iterate 0..(IN_DATA_NS-1) inclusive; `0..IN_DATA_NS` would be
    // off-by-one (inclusive ranges) and index out-of-bounds.
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      acc_w = ($bits(acc_w) > OUT_W ? $bits(acc_w) : OUT_W)'(acc_w + OUT_W'($unsigned(data_r[i])));
    end
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      for (int __ri0 = 0; __ri0 < IN_DATA_NS; __ri0++) begin
        data_r[__ri0] <= 0;
      end
      lat_valid_r <= 1'b0;
      o_data <= 0;
      o_valid <= 1'b0;
    end else begin
      // Stage 0: capture inputs into internal regs when i_valid
      if (i_valid) begin
        lat_valid_r <= 1'b1;
        for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
          data_r[i] <= i_data[i * IN_DATA_WIDTH +: IN_DATA_WIDTH];
        end
      end else begin
        lat_valid_r <= 1'b0;
      end
      // Stage 1 (output register stage): assign the pipe_reg outputs using the
      // pre-update lat_valid_r and the combinational sum computed from data_r.
      o_valid <= lat_valid_r;
      o_data <= acc_w;
    end
  end

endmodule

