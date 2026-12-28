module dbi_enc #(
  localparam int GROUP_W = 20,
  localparam int CNT_W = $clog2(GROUP_W + 1)
) (
  input logic clk,
  input logic rst_n,
  input logic [39:0] data_in,
  output logic [39:0] data_out,
  output logic [1:0] dbi_cntrl
);

  logic [19:0] in_lo;
  logic [19:0] in_hi;
  logic [19:0] prev_lo;
  logic [19:0] prev_hi;
  logic [19:0] diff0;
  logic [19:0] diff1;
  logic [CNT_W-1:0] cnt0;
  logic [CNT_W-1:0] cnt1;
  logic [0:0] dbi0_bit;
  logic [0:0] dbi1_bit;
  logic [1:0] dbi_next;
  logic [19:0] out_lo;
  logic [19:0] out_hi;
  logic [39:0] data_out_next;
  // Local parameters
  // needs to represent 0..20 -> 5 bits
  // Stored previous transmitted data (initialized to zero after reset)
  logic [39:0] prev_r;
  // Split inputs and previous state into groups
  assign in_lo = data_in[19:0];
  assign in_hi = data_in[39:20];
  assign prev_lo = prev_r[19:0];
  assign prev_hi = prev_r[39:20];
  // Difference vectors
  assign diff0 = in_lo ^ prev_lo;
  assign diff1 = in_hi ^ prev_hi;
  // Population count for 20 bits (explicit resize and wrapping add)
  assign cnt0 = CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'(CNT_W'(diff0[0]) + CNT_W'(diff0[1]))) + CNT_W'(diff0[2]))) + CNT_W'(diff0[3]))) + CNT_W'(diff0[4]))) + CNT_W'(diff0[5]))) + CNT_W'(diff0[6]))) + CNT_W'(diff0[7]))) + CNT_W'(diff0[8]))) + CNT_W'(diff0[9]))) + CNT_W'(diff0[10]))) + CNT_W'(diff0[11]))) + CNT_W'(diff0[12]))) + CNT_W'(diff0[13]))) + CNT_W'(diff0[14]))) + CNT_W'(diff0[15]))) + CNT_W'(diff0[16]))) + CNT_W'(diff0[17]))) + CNT_W'(diff0[18]))) + CNT_W'(diff0[19]));
  assign cnt1 = CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'((CNT_W'(CNT_W'(diff1[0]) + CNT_W'(diff1[1]))) + CNT_W'(diff1[2]))) + CNT_W'(diff1[3]))) + CNT_W'(diff1[4]))) + CNT_W'(diff1[5]))) + CNT_W'(diff1[6]))) + CNT_W'(diff1[7]))) + CNT_W'(diff1[8]))) + CNT_W'(diff1[9]))) + CNT_W'(diff1[10]))) + CNT_W'(diff1[11]))) + CNT_W'(diff1[12]))) + CNT_W'(diff1[13]))) + CNT_W'(diff1[14]))) + CNT_W'(diff1[15]))) + CNT_W'(diff1[16]))) + CNT_W'(diff1[17]))) + CNT_W'(diff1[18]))) + CNT_W'(diff1[19]));
  // DBI control: set when more than 10 bits differ
  assign dbi0_bit = cnt0 > 10 ? 1 : 0;
  assign dbi1_bit = cnt1 > 10 ? 1 : 0;
  assign dbi_next = {dbi1_bit, dbi0_bit};
  // Generate next output groups (invert when control bit is set)
  assign out_lo = dbi0_bit == 1 ? ~in_lo : in_lo;
  assign out_hi = dbi1_bit == 1 ? ~in_hi : in_hi;
  assign data_out_next = {out_hi, out_lo};
  // Registered update: outputs synchronized to destination clock domain
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      data_out <= 0;
      dbi_cntrl <= 0;
      prev_r <= 0;
    end else begin
      data_out <= data_out_next;
      dbi_cntrl <= dbi_next;
      // previous data is the transmitted (post-DBI) word from this cycle
      prev_r <= data_out_next;
    end
  end

endmodule

