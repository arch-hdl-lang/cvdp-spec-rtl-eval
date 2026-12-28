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

  logic [POLY_LENGTH-1:0] ONES_PL;
  logic [WIDTH-1:0] ONES_W;
  // helpers: all-ones constants sized to parameters
  assign ONES_PL = ~POLY_LENGTH'(0);
  assign ONES_W = ~WIDTH'(0);
  // PRBS shift register state
  logic [POLY_LENGTH-1:0] lfsr_r;
  // Intermediate combinational vectors used to produce WIDTH serial bits in one cycle
  logic [WIDTH + 1-1:0] [POLY_LENGTH-1:0] gen_states;
  logic [WIDTH + 1-1:0] [POLY_LENGTH-1:0] load_states;
  logic [WIDTH-1:0] gen_out;
  logic [WIDTH-1:0] err_vec;
  // Default clock domain for sequential blocks
  // Combinational expansion: simulate WIDTH LFSR steps to produce parallel outputs
  always_comb begin
    // seed the state arrays with the current register
    gen_states[0] = lfsr_r;
    load_states[0] = lfsr_r;
    // default outputs to zero to ensure full assignment in all paths
    gen_out = 0;
    err_vec = 0;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      // next state after shifting right and inserting feedback at MSB
      gen_states[i + 1] = {gen_states[i][POLY_LENGTH - 1] ^ gen_states[i][POLY_TAP - 1], gen_states[i][POLY_LENGTH - 1:1]};
      // serial output bit for this step is the LSB shifted out
      gen_out[i] = gen_states[i][0];
      // load path: shift in incoming data_in bit as MSB for checker mode
      load_states[i + 1] = {data_in[i], load_states[i][POLY_LENGTH - 1:1]};
      // error bit: XOR of incoming bit and expected PRBS bit
      err_vec[i] = data_in[i] ^ gen_states[i][0];
    end
  end
  // Sequential update: synchronous reset, then mode-dependent update
  always_ff @(posedge clk) begin
    if (rst) begin
      // synchronous reset: initialize registers and output to all ones
      lfsr_r <= ONES_PL;
      data_out <= ONES_W;
    end else if (CHECK_MODE == 0) begin
      // Generator mode: advance local LFSR by WIDTH steps and emit generated bits
      lfsr_r <= gen_states[WIDTH];
      data_out <= gen_out;
    end else begin
      // Checker mode: load incoming bits into LFSR (so receiver follows stream)
      // and emit per-bit XOR (non-zero indicates error)
      lfsr_r <= load_states[WIDTH];
      data_out <= err_vec;
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge clk) disable iff (rst) (((!(rst)) && (CHECK_MODE == 0)) |-> (int'(WIDTH) < (0))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_prbs_gen._auto_bound_vec_0");
  _auto_bound_vec_1: assert property (@(posedge clk) disable iff (rst) (((!(rst)) && (!(CHECK_MODE == 0))) |-> (int'(WIDTH) < (0))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_prbs_gen._auto_bound_vec_1");
  // synopsys translate_on

endmodule

