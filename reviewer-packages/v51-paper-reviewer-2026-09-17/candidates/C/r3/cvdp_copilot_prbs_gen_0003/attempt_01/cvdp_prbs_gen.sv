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
  logic [WIDTH + 1-1:0] [POLY_LENGTH-1:0] shift_state_g;
  logic [WIDTH-1:0] fb_g;
  // Checker path nets
  logic [WIDTH-1:0] chk_error;
  logic [POLY_LENGTH-1:0] chk_next;
  logic [WIDTH + 1-1:0] [POLY_LENGTH-1:0] shift_state_c;
  // Combinational expansion: simulate WIDTH successive LFSR shifts in-comb
  // Silence Verilator ALWCOMBORDER warnings that arise from the deliberate
  // read-then-write pattern used to unroll the shift chain.
  // verilator lint_off ALWCOMBORDER
  always_comb begin
    // generator expansion
    shift_state_g[0] = lfsr_r;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      gen_expected[i] = shift_state_g[i][0];
      fb_g[i] = shift_state_g[i][POLY_LENGTH - 1] ^ shift_state_g[i][POLY_TAP - 1];
      shift_state_g[i + 1] = {fb_g[i], shift_state_g[i][POLY_LENGTH - 1:1]};
    end
    gen_next = shift_state_g[WIDTH];
    // checker expansion
    shift_state_c[0] = lfsr_r;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      chk_error[i] = data_in[i] ^ shift_state_c[i][0];
      shift_state_c[i + 1] = {data_in[i], shift_state_c[i][POLY_LENGTH - 1:1]};
    end
    chk_next = shift_state_c[WIDTH];
  end
  // verilator lint_on ALWCOMBORDER
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out <= (1 << WIDTH) - 1;
      lfsr_r <= (1 << POLY_LENGTH) - 1;
    end else begin
      if (rst) begin
        lfsr_r <= (1 << POLY_LENGTH) - 1;
        data_out <= (1 << WIDTH) - 1;
      end else if (CHECK_MODE == 0) begin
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

