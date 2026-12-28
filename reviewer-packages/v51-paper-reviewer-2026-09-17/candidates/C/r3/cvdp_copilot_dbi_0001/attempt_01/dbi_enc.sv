// DBI encoder: splits 40-bit input into two 20-bit groups, compares each
// group against previous codeword group (previous cycle's output), and
// inverts the group when more than 10 bits differ. Active-low async reset.
module dbi_enc (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  // Stored previous codeword (previous cycle's data_out)
  logic [39:0] prev_r;
  // Combinational intermediates
  logic [19:0] g1_cur;
  logic [19:0] g0_cur;
  logic [19:0] prev_g1;
  logic [19:0] prev_g0;
  logic [19:0] xor1_w;
  logic [19:0] xor0_w;
  logic [4:0] diff1_count;
  logic [4:0] diff0_count;
  logic [1:0] ctrl_next;
  logic [39:0] out_next;
  logic c1;
  logic c0;
  logic [19:0] out_g1;
  logic [19:0] out_g0;
  // Slice current and previous groups
  assign g1_cur = data_in[39:20];
  assign g0_cur = data_in[19:0];
  assign prev_g1 = prev_r[39:20];
  assign prev_g0 = prev_r[19:0];
  always_comb begin
    xor1_w = g1_cur ^ prev_g1;
    xor0_w = g0_cur ^ prev_g0;
    // popcount of differing bits (20-bit groups) into 5-bit counters
    diff1_count = 0;
    diff0_count = 0;
    for (int i = 0; i <= 19; i++) begin
      diff1_count = ($bits(diff1_count) > $bits(xor1_w[i]) ? $bits(diff1_count) : $bits(xor1_w[i]))'(diff1_count + xor1_w[i]);
      diff0_count = ($bits(diff0_count) > $bits(xor0_w[i]) ? $bits(diff0_count) : $bits(xor0_w[i]))'(diff0_count + xor0_w[i]);
    end
    // control bits: set when more than 10 bits differ
    // ctrl_next[1] -> group1 (MSBs), ctrl_next[0] -> group0 (LSBs)
    c1 = diff1_count > 10;
    c0 = diff0_count > 10;
    ctrl_next = {c1, c0};
    // generate output groups (invert when corresponding control is high)
    out_g1 = c1 ? ~g1_cur : g1_cur;
    out_g0 = c0 ? ~g0_cur : g0_cur;
    out_next = {out_g1, out_g0};
  end
  // Register updates: outputs are registered (synchronized to destination clk)
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_r <= 0;
    end else begin
      data_out <= out_next;
      dbi_cntrl <= ctrl_next;
      // previous codeword updated to the current transmitted codeword
      prev_r <= out_next;
    end
  end

endmodule

