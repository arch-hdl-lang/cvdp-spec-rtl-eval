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
/// (input capture + two-stage output pipeline) and presented on o_data with o_valid asserted.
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
  // Three-stage pipeline for data and valid to guarantee two-cycle latency from input
  // sample (i_data / i_valid at clock edge) to output (o_data / o_valid).
  logic [OUT_W-1:0] sum_r0;
  logic [OUT_W-1:0] sum_r1;
  logic [OUT_W-1:0] sum_r2;
  logic valid_r0;
  logic valid_r1;
  logic valid_r2;
  // Combinational sum of flattened input vector (no internal re-ordering)
  logic [OUT_W-1:0] sum_comb;
  logic [OUT_W-1:0] acc;
  // Drive outputs from the final pipeline stage
  assign o_data = sum_r2;
  assign o_valid = valid_r2;
  always_comb begin
    acc = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      // extract each lane and widen to OUT_W before adding (use wrapping arithmetic)
      acc = ($bits(acc) > OUT_W ? $bits(acc) : OUT_W)'(acc + OUT_W'(i_data[i * IN_DATA_WIDTH +: IN_DATA_WIDTH]));
    end
    sum_comb = acc;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      sum_r0 <= 0;
      sum_r1 <= 0;
      sum_r2 <= 0;
      valid_r0 <= 1'b0;
      valid_r1 <= 1'b0;
      valid_r2 <= 1'b0;
    end else begin
      // Stage the combinational sum and validity through a 3-stage shift to achieve
      // a fixed two-clock-cycle latency from input sample -> output.
      sum_r0 <= sum_comb;
      sum_r1 <= sum_r0;
      sum_r2 <= sum_r1;
      valid_r0 <= i_valid;
      valid_r1 <= valid_r0;
      valid_r2 <= valid_r1;
    end
  end

endmodule

