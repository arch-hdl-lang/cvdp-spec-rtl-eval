//! ---
//! spec_md: doc/specs/dbi_enc.md
//! tags: [dbi, encoder, lowpower]
//! ---
//!
//! DBI encoder for 40-bit words split into two 20-bit groups. Each group is
//! inverted when the per-group Hamming distance to the previously-transmitted
//! group exceeds 10. Previous-word state is the last transmitted encoded word.
/// 40-bit Data Bus Inversion (DBI) encoder.
///
/// Splits 40-bit input into two 20-bit groups; per-group inversion decision
/// (dbi_cntrl) is set when the Hamming distance vs the previous transmitted
/// group's bits is > 10. Previous word initialized to zero on reset.
module dbi_enc (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  logic [19:0] g1_curr;
  logic [19:0] g0_curr;
  logic [19:0] g1_prev;
  logic [19:0] g0_prev;
  logic [1:0] ctrl_vec;
  logic [19:0] g1_out;
  logic [19:0] g0_out;
  logic [39:0] encoded_comb;
  // Registered outputs: 1-cycle visible latency, reset to zero (active-low async)
  // Holds the previously transmitted encoded word (used for Hamming distance)
  logic [39:0] prev_data;
  // Split current and previous groups
  assign g1_curr = data_in[39:20];
  assign g0_curr = data_in[19:0];
  assign g1_prev = prev_data[39:20];
  assign g0_prev = prev_data[19:0];
  // Intermediate nets
  logic [19:0] diff1;
  logic [19:0] diff0;
  logic [5:0] cnt1;
  logic [5:0] cnt0;
  logic ctrl1;
  logic ctrl0;
  assign ctrl_vec = {ctrl1, ctrl0};
  // Compute per-group XOR and popcount (summation of bit diffs) in comb
  // zero the counters then accumulate each bit (0..19)
  // control bit: set when more than 10 bits differ
  // Create encoded groups by XORing with replicated control bit (invert when ctrl=1)
  assign g1_out = g1_curr ^ {20{ctrl1}};
  assign g0_out = g0_curr ^ {20{ctrl0}};
  assign encoded_comb = {g1_out, g0_out};
  always_comb begin
    diff1 = g1_curr ^ g1_prev;
    diff0 = g0_curr ^ g0_prev;
    cnt1 = 0;
    cnt0 = 0;
    for (int i = 0; i <= 19; i++) begin
      cnt1 = ($bits(cnt1) > $bits(diff1[i]) ? $bits(cnt1) : $bits(diff1[i]))'(cnt1 + $unsigned(diff1[i]));
      cnt0 = ($bits(cnt0) > $bits(diff0[i]) ? $bits(cnt0) : $bits(diff0[i]))'(cnt0 + $unsigned(diff0[i]));
    end
    ctrl1 = cnt1 > 10;
    ctrl0 = cnt0 > 10;
  end
  // Sequential updates: latch outputs and update previous-data with the encoded word
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_data <= 0;
    end else begin
      prev_data <= encoded_comb;
      data_out <= encoded_comb;
      dbi_cntrl <= ctrl_vec;
    end
  end

endmodule

