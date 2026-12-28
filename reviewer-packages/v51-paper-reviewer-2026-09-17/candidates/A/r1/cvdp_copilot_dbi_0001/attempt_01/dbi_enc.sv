//! ---
//! spec_md: doc/specs/dbi_enc.md
//! tags: [dbi, encoder, low_power]
//! refs:
//!   - "Data Bus Inversion (DBI) encoder - spec"
//! ---
//!
//! DBI encoder for 40-bit words split into two 20-bit groups. Each group is compared
//! against the previously transmitted (encoded) group; if more than 10 bits differ,
//! the group is inverted and its control bit set. The encoded 40-bit word and 2-bit
//! control vector are registered outputs with a 1-cycle latency.
/// DBI encoder top-level module.
/// Splits 40-bit input into two 20-bit groups, computes per-group inversion control
/// based on >10 bit differences vs previous transmitted word, emits encoded output.
module dbi_enc (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  logic [19:0] curr0;
  logic [19:0] curr1;
  logic [19:0] prev0;
  logic [19:0] prev1;
  logic ctrl0;
  logic ctrl1;
  logic [19:0] out0;
  logic [19:0] out1;
  logic [39:0] next_encoded;
  // Previous transmitted (encoded) data used for next-cycle comparison.
  logic [39:0] prev_data;
  // Split current input and previous stored data into 20-bit groups.
  assign curr0 = data_in[19:0];
  assign curr1 = data_in[39:20];
  assign prev0 = prev_data[19:0];
  assign prev1 = prev_data[39:20];
  // Difference masks (bit=1 indicates a toggle vs previous).
  logic [19:0] diff0;
  logic [19:0] diff1;
  // Population count of differing bits (0..20) — 5 bits enough (0..31).
  logic [4:0] cnt0;
  logic [4:0] cnt1;
  // accumulate 1 for each set bit (resize single-bit to 5-bit before add)
  // Control bits: set when more than 10 bits differ (i.e., >= 11)
  assign ctrl0 = cnt0 > 10;
  assign ctrl1 = cnt1 > 10;
  // Apply inversion when control asserts; invert by XOR with {20{1}}.
  assign out0 = ctrl0 ? curr0 ^ {20{1'd1}} : curr0;
  assign out1 = ctrl1 ? curr1 ^ {20{1'd1}} : curr1;
  // Next-cycle transmitted (encoded) word concatenation.
  assign next_encoded = {out1, out0};
  assign diff0 = curr0 ^ prev0;
  assign diff1 = curr1 ^ prev1;
  always_comb begin
    cnt0 = 0;
    cnt1 = 0;
    for (int i = 0; i <= 19; i++) begin
      cnt0 = ($bits(cnt0) > 5 ? $bits(cnt0) : 5)'(cnt0 + 5'(diff0[i]));
      cnt1 = ($bits(cnt1) > 5 ? $bits(cnt1) : 5)'(cnt1 + 5'(diff1[i]));
    end
  end
  // Registered outputs and update previous-data register on clock.
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_data <= 0;
    end else begin
      // prev_data holds the encoded word from the last cycle
      prev_data <= next_encoded;
      // outputs are 1-cycle pipe_reg, reflect next_encoded after one clock
      data_out <= next_encoded;
      // dbi_cntrl: [1] for MSB group, [0] for LSB group
      dbi_cntrl <= {ctrl1, ctrl0};
    end
  end

endmodule

