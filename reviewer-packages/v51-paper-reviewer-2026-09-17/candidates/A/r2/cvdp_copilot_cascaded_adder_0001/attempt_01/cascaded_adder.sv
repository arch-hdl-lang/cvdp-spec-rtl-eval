//! ---
//! spec_md: doc/specs/cascaded_adder.md
//! tags: [adder, pipeline, latency]
//! ---
//!
//! Cascaded adder: registers input on i_valid, sums IN_DATA_NS elements of width IN_DATA_WIDTH,
//! and presents the registered sum on o_data two cycles later with o_valid asserted.
/// Cascaded adder.
///
/// Samples i_data when i_valid is high. Performs a combinational cascaded addition of the
/// IN_DATA_NS elements (flattened in i_data). The result is registered and presented on o_data
/// with o_valid asserted. Total latency: two clock cycles (input register + output register).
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

  // Internal pipeline registers (asynchronous active-low reset)
  logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] stage_in;
  logic stage_in_valid;
  logic [OUT_W-1:0] stage_sum;
  logic stage_sum_valid;
  logic [OUT_W-1:0] o_data_reg;
  logic o_valid_reg;
  // Combinational helpers (wires)
  logic [OUT_W-1:0] acc;
  logic [OUT_W-1:0] sum_comb;
  // Export outputs
  assign o_data = o_data_reg;
  assign o_valid = o_valid_reg;
  // Combinational cascade sum: iterate over elements in a comb block
  always_comb begin
    acc = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      acc = ($bits(acc) > OUT_W ? $bits(acc) : OUT_W)'(acc + OUT_W'(stage_in[i * IN_DATA_WIDTH +: IN_DATA_WIDTH]));
    end
    sum_comb = acc;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      o_data_reg <= 0;
      o_valid_reg <= 1'b0;
      stage_in <= 0;
      stage_in_valid <= 1'b0;
      stage_sum <= 0;
      stage_sum_valid <= 1'b0;
    end else begin
      // register input when i_valid
      if (i_valid) begin
        stage_in <= i_data;
      end
      stage_in_valid <= i_valid;
      // capture combinational sum one cycle later
      if (stage_in_valid) begin
        stage_sum <= sum_comb;
      end
      stage_sum_valid <= stage_in_valid;
      // final register for output (adds the second cycle)
      if (stage_sum_valid) begin
        o_data_reg <= stage_sum;
      end
      o_valid_reg <= stage_sum_valid;
    end
  end

endmodule

