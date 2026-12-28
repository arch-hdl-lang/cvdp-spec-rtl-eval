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
/// IN_DATA_NS elements (flattened in i_data). The result is delivered after two clock cycles
/// (input capture + output register) and presented on o_data with o_valid asserted.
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

  // Output width sized to hold full sum without overflow
  // Two-stage pipeline: one stage to register input capture, second to register output sum.
  logic [OUT_W-1:0] sum_r0;
  logic [OUT_W-1:0] sum_r1;
  logic valid_r0;
  logic valid_r1;
  // Combinational sum of flattened input vector computed directly from i_data
  logic [OUT_W-1:0] sum_comb;
  logic [OUT_W-1:0] acc;
  // Drive outputs from the final pipeline stage
  assign o_data = sum_r1;
  assign o_valid = valid_r1;
  // combinational accumulation across lanes
  // use a compile-time unrolled for to extract each lane and widen before adding
  always_comb begin
    acc = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      acc = ($bits(acc) > OUT_W ? $bits(acc) : OUT_W)'(acc + OUT_W'(i_data[i * IN_DATA_WIDTH +: IN_DATA_WIDTH]));
    end
    sum_comb = acc;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      sum_r0 <= 0;
      sum_r1 <= 0;
      valid_r0 <= 1'b0;
      valid_r1 <= 1'b0;
    end else begin
      // Stage 0: capture combinational sum computed from the input vector (this captures
      // the value corresponding to the i_data present at the rising edge)
      sum_r0 <= sum_comb;
      valid_r0 <= i_valid;
      // Stage 1: output register (final result visible and o_valid asserted here)
      sum_r1 <= sum_r0;
      valid_r1 <= valid_r0;
    end
  end

endmodule

