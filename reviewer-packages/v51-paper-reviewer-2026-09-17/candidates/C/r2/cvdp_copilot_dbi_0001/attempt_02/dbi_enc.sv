// Data Bus Inversion (DBI) encoder
// Splits 40-bit input into two 20-bit groups. For each group, if the
// number of bit differences versus the previous transmitted codeword
// exceeds 10, the group is inverted and the corresponding control bit
// is asserted. Previous codeword is the last transmitted data_out.
module dbi_enc (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  logic [19:0] g1_in;
  logic [19:0] g0_in;
  logic [19:0] g1_prev;
  logic [19:0] g0_prev;
  logic [19:0] dif1;
  logic [19:0] dif0;
  logic ctrl1;
  logic ctrl0;
  logic [19:0] out_g1;
  logic [19:0] out_g0;
  logic [39:0] next_out;
  logic [1:0] next_ctrl;
  // active-low asynchronous reset
  // registered outputs: 1-cycle registered view (synchronized)
  // default reset for internal regs (async, active-low per rst_n)
  // previous transmitted codeword (stored for next comparison)
  logic [39:0] prev_r;
  // wires/lets for combinational logic
  assign g1_in = data_in[39:20];
  assign g0_in = data_in[19:0];
  assign g1_prev = prev_r[39:20];
  assign g0_prev = prev_r[19:0];
  assign dif1 = g1_in ^ g1_prev;
  assign dif0 = g0_in ^ g0_prev;
  // encoded groups (invert when control bit asserted) and outputs are driven
  // from the sequential block below after the per-group control logic.
  logic [4:0] cnt1;
  logic [4:0] cnt0;
  assign ctrl1 = cnt1 > 10;
  assign ctrl0 = cnt0 > 10;
  assign out_g1 = ctrl1 ? ~g1_in : g1_in;
  assign out_g0 = ctrl0 ? ~g0_in : g0_in;
  assign next_out = {out_g1, out_g0};
  assign next_ctrl = {ctrl1, ctrl0};
  // Combinational: compute popcounts into cnt1/cnt0
  // count differing bits: iterate bits 0..19 (20 bits)
  always_comb begin
    cnt1 = 0;
    cnt0 = 0;
    for (int i = 0; i <= 19; i++) begin
      cnt1 = ($bits(cnt1) > 5 ? $bits(cnt1) : 5)'(cnt1 + 5'(dif1[i]));
      cnt0 = ($bits(cnt0) > 5 ? $bits(cnt0) : 5)'(cnt0 + 5'(dif0[i]));
    end
  end
  // Sequential: register outputs and update previous codeword
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_r <= 0;
    end else begin
      // pipe_reg outputs: write with @1 to indicate 1-cycle registered output
      data_out <= next_out;
      dbi_cntrl <= next_ctrl;
      // store transmitted codeword for next comparison
      prev_r <= next_out;
    end
  end

endmodule

