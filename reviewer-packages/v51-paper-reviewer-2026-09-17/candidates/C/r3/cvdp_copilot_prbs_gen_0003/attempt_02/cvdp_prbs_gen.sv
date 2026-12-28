module cvdp_prbs_gen #(
  parameter int CHECK_MODE = 0,
  parameter int POLY_LENGTH = 31,
  parameter int POLY_TAP = 3,
  parameter int WIDTH = 16
) (
  input logic clk,
  input logic rst,
  input logic [WIDTH-1:0] data_in,
  output logic [WIDTH-1:0] data_out
);

  // PRBS state register: seeded to all ones on reset
  logic [POLY_LENGTH-1:0] lfsr_r;
  // Generator path nets
  logic [WIDTH-1:0] gen_expected;
  logic [POLY_LENGTH-1:0] gen_next;
  // temporaries for combinational unrolled shift
  logic [POLY_LENGTH-1:0] cur_g_tmp;
  logic [POLY_LENGTH-1:0] cur_c_tmp;
  // Checker path nets
  logic [WIDTH-1:0] chk_error;
  logic [POLY_LENGTH-1:0] chk_next;
  // Combinational expansion: simulate WIDTH successive LFSR shifts in-comb
  // Use a single temporary LFSR value and advance it WIDTH times. This
  // avoids generating multi-dimensional packed arrays that index with a
  // variable (which produces Verilog packed selects not supported by some
  // simulators). The logic computes both the generator's expected output
  // and the checker next-state/error vector in combinational fashion.
  always_comb begin
    cur_g_tmp = lfsr_r;
    cur_c_tmp = lfsr_r;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      // generator: output bit is LSB of current state
      gen_expected[i] = cur_g_tmp[0];
      // feedback for next shift (msb = XOR of tap and msb)
      cur_g_tmp = {cur_g_tmp[POLY_LENGTH - 1] ^ cur_g_tmp[POLY_TAP - 1], cur_g_tmp[POLY_LENGTH - 1:1]};
      // checker: expected bit is LSB of current checker state; incoming
      // data becomes the new MSB for the checker shift.
      chk_error[i] = data_in[i] ^ cur_c_tmp[0];
      cur_c_tmp = {data_in[i], cur_c_tmp[POLY_LENGTH - 1:1]};
    end
    gen_next = cur_g_tmp;
    chk_next = cur_c_tmp;
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out <= (1 << WIDTH) - 1;
      lfsr_r <= (1 << POLY_LENGTH) - 1;
    end else begin
      unique if (CHECK_MODE == 0) begin
        lfsr_r <= gen_next;
        data_out <= gen_expected;
      end else begin
        lfsr_r <= chk_next;
        data_out <= chk_error;
      end
    end
  end
  // Module-level sanity assertions
  // synopsys translate_off
  poly_tap_range: assert property (@(posedge clk) disable iff (rst) POLY_TAP >= 1 && POLY_TAP <= POLY_LENGTH)
    else $fatal(1, "ASSERTION FAILED: cvdp_prbs_gen.poly_tap_range");
  width_positive: assert property (@(posedge clk) disable iff (rst) WIDTH >= 1)
    else $fatal(1, "ASSERTION FAILED: cvdp_prbs_gen.width_positive");
  // synopsys translate_on

endmodule

