//! ---
//! spec_md: doc/specs/dbi_enc.md
//! tags: [dbi, encoder, bus-inversion]
//! refs: []
//! ---
//!
//! DBI encoder. Splits 40-bit input into two 20-bit groups, compares each group
//! against the previously transmitted 20-bit group, and inverts that group's
//! bits when the number of differing bits exceeds 10 (per-group). Produces a
//! registered 40-bit output and a 2-bit registered control vector.
/// 40-bit Data Bus Inversion (DBI) encoder.
///
/// Per-group (20-bit) inversion decision: if more than 10 bits differ vs the
/// previously transmitted group, invert this group's bits and set the control bit.
module dbi_enc (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  // Registered outputs (1-cycle observed latency). Reset to zero when rst_n asserted.
  // Stored copy of the previously-transmitted 40-bit word (used for comparisons).
  logic [39:0] prev_data;
  // Internal wires / slices.
  logic [19:0] g1_in;
  logic [19:0] g0_in;
  logic [19:0] prev_g1;
  logic [19:0] prev_g0;
  logic [19:0] diff1;
  logic [19:0] diff0;
  logic [5:0] cnt1;
  // up to 20 -> needs 5 bits; use 6 for safety
  logic [5:0] cnt0;
  logic [0:0] bit1;
  logic [0:0] bit0;
  logic [1:0] ctrl_bits;
  logic [39:0] next_out;
  logic [19:0] out_g1;
  logic [19:0] out_g0;
  assign g1_in = data_in[39:20];
  assign g0_in = data_in[19:0];
  assign prev_g1 = prev_data[39:20];
  assign prev_g0 = prev_data[19:0];
  assign diff1 = g1_in ^ prev_g1;
  assign diff0 = g0_in ^ prev_g0;
  always_comb begin
    // popcount diff1 into cnt1
    cnt1 = 0;
    for (int i = 0; i <= 19; i++) begin
      cnt1 = ($bits(cnt1) > $bits(diff1[i] ? 6'(1) : 6'(0)) ? $bits(cnt1) : $bits(diff1[i] ? 6'(1) : 6'(0)))'(cnt1 + (diff1[i] ? 6'(1) : 6'(0)));
    end
    // popcount diff0 into cnt0
    cnt0 = 0;
    for (int i = 0; i <= 19; i++) begin
      cnt0 = ($bits(cnt0) > $bits(diff0[i] ? 6'(1) : 6'(0)) ? $bits(cnt0) : $bits(diff0[i] ? 6'(1) : 6'(0)))'(cnt0 + (diff0[i] ? 6'(1) : 6'(0)));
    end
    // control bits as sized 1-bit values
    bit1 = cnt1 > 10 ? 1'(1) : 1'(0);
    bit0 = cnt0 > 10 ? 1'(1) : 1'(0);
    ctrl_bits = {bit1, bit0};
    // form next output: invert group when its control bit is high
    out_g1 = ctrl_bits[1] ? ~g1_in : g1_in;
    out_g0 = ctrl_bits[0] ? ~g0_in : g0_in;
    next_out = {out_g1, out_g0};
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_data <= 0;
    end else begin
      // update the stored previous-transmitted word to the newly-formed codeword
      prev_data <= next_out;
      // drive registered outputs with one-cycle observation latency
      dbi_cntrl <= ctrl_bits;
      data_out <= next_out;
    end
  end

endmodule

