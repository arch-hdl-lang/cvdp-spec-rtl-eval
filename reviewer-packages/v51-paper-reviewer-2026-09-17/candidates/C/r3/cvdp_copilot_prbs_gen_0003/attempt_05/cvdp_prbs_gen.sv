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
  // temporaries to avoid ranged part-selects in procedural code
  logic [0:0] fb;
  logic [POLY_LENGTH-1:0] shifted_g;
  logic [POLY_LENGTH-1:0] shifted_c;
  // Combinational expansion: simulate WIDTH successive LFSR shifts in-comb
  // Use a single temporary LFSR value and advance it WIDTH times. This
  // avoids generating multi-dimensional packed arrays that index with a
  // variable (which produces Verilog packed selects not supported by some
  // simulators). The logic computes both the generator's expected output
  // and the checker next-state/error vector in combinational fashion.
  // We avoid wide/ranged part-selects inside procedural code by
  // implementing the shift as explicit per-bit assignments. This
  // prevents some simulators from generating unsupported constant
  // selects in always blocks.
  // compute feedback bit (XOR of MSB and tap)
  // build shifted vector explicitly
  // build shifted checker state explicitly (shift in received bit)
  // select next-state and output vectors based on mode in comb to
  // avoid constant-selects inside sequential processes which some
  // simulators (Icarus) reject when they appear in always blocks.
  logic [POLY_LENGTH-1:0] next_lfsr;
  logic [WIDTH-1:0] next_data;
  always_comb begin
    cur_g_tmp = lfsr_r;
    cur_c_tmp = lfsr_r;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      gen_expected[(WIDTH - 1) - i] = cur_g_tmp[0];
      fb = cur_g_tmp[POLY_LENGTH - 1] ^ cur_g_tmp[POLY_TAP - 1];
      for (int j = 0; j <= POLY_LENGTH - 2; j++) begin
        shifted_g[j] = cur_g_tmp[j + 1];
      end
      shifted_g[POLY_LENGTH - 1] = fb;
      cur_g_tmp = shifted_g;
      chk_error[(WIDTH - 1) - i] = data_in[(WIDTH - 1) - i] ^ cur_c_tmp[0];
      for (int j = 0; j <= POLY_LENGTH - 2; j++) begin
        shifted_c[j] = cur_c_tmp[j + 1];
      end
      shifted_c[POLY_LENGTH - 1] = data_in[(WIDTH - 1) - i];
      cur_c_tmp = shifted_c;
    end
    gen_next = cur_g_tmp;
    chk_next = cur_c_tmp;
  end
  assign next_lfsr = CHECK_MODE == 0 ? gen_next : chk_next;
  assign next_data = CHECK_MODE == 0 ? gen_expected : chk_error;
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out <= (1 << WIDTH) - 1;
      lfsr_r <= (1 << POLY_LENGTH) - 1;
    end else begin
      lfsr_r <= next_lfsr;
      data_out <= next_data;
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

