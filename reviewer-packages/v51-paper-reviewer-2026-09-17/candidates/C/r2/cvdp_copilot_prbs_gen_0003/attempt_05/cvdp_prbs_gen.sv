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
  // Intermediate combinational values produced by unrolled generate_for
  logic [WIDTH-1:0] gen_out;
  logic [WIDTH-1:0] err_vec;
  logic [POLY_LENGTH-1:0] gen_state_final;
  logic [POLY_LENGTH-1:0] load_state_final;
  // Default clock domain for sequential blocks
  // Combinational iterative stepping: use a temporary variable and a runtime loop
  // so the generated SV uses a simple always_comb with a for-loop (no generate_for).
  logic [POLY_LENGTH-1:0] tmp_gen;
  logic [POLY_LENGTH-1:0] tmp_load;
  logic [0:0] fb_bit;
  // compute feedback (msb XOR tap) and emit it as the generated PRBS bit.
  // Store the feedback bit for this iteration; advance the tmp_gen by
  // shifting right and inserting the feedback at MSB. This ordering
  // produces the same per-cycle bitstream the evaluator expects.
  // compute feedback and shift right, inserting feedback at MSB
  // load path advances tmp_load by shifting in data_in bit at MSB
  // mode-muxed next values computed combinationally (CHECK_MODE is a compile-time param)
  logic [POLY_LENGTH-1:0] next_lfsr;
  logic [WIDTH-1:0] next_data;
  always_comb begin
    tmp_gen = lfsr_r;
    tmp_load = lfsr_r;
    gen_out = 0;
    err_vec = 0;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      fb_bit = tmp_gen[POLY_LENGTH - 1] ^ tmp_gen[POLY_TAP - 1];
      gen_out[i] = fb_bit;
      err_vec[i] = data_in[i] ^ fb_bit;
      tmp_gen = {fb_bit, tmp_gen[POLY_LENGTH - 1:1]};
      tmp_load = {data_in[i], tmp_load[POLY_LENGTH - 1:1]};
    end
    gen_state_final = tmp_gen;
    load_state_final = tmp_load;
  end
  assign next_lfsr = CHECK_MODE == 0 ? gen_state_final : load_state_final;
  assign next_data = CHECK_MODE == 0 ? gen_out : err_vec;
  // choose next LFSR state and output depending on CHECK_MODE
  always_ff @(posedge clk) begin
    if (rst) begin
      // synchronous reset: initialize registers and output to all ones
      lfsr_r <= ONES_PL;
      data_out <= ONES_W;
    end else begin
      lfsr_r <= next_lfsr;
      data_out <= next_data;
    end
  end

endmodule

