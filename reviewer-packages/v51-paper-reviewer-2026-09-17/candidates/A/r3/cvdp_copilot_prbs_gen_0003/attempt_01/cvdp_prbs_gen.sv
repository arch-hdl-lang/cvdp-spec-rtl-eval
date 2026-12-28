//! ---
//! spec_md: doc/specs/cvdp_prbs_gen.md
//! tags: [prbs, lfsr, checker]
//! ---
//!
//! PRBS generator/checker (parallel WIDTH-bit per-cycle output). Parameterizable
//! polynomial length and tap; supports GENERATOR (CHECK_MODE=0) and CHECKER (1).
/// PRBS generator/checker top-level module.
/// Emits WIDTH bits per cycle by advancing an LFSR WIDTH steps each clock.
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

  function automatic logic [WIDTH-1:0] prbs_word(input logic [POLY_LENGTH-1:0] s);
    logic [POLY_LENGTH-1:0] tmp;
    logic [WIDTH-1:0] res;
    logic fb;
    logic [POLY_LENGTH-1:0] next;
    logic [0:0] bit1;
    logic [WIDTH-1:0] shifted;
    tmp = s;
    res = 0;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      fb = tmp[POLY_LENGTH - 1] ^ tmp[POLY_TAP - 1];
      next = {fb, tmp[POLY_LENGTH - 1:1]};
      bit1 = $unsigned(next[0]);
      shifted = WIDTH'(bit1) << i;
      res = res | shifted;
      tmp = next;
    end
    prbs_word = res;
  endfunction
  
  function automatic logic [POLY_LENGTH-1:0] prbs_advance(input logic [POLY_LENGTH-1:0] s);
    logic [POLY_LENGTH-1:0] tmp;
    logic fb;
    logic [POLY_LENGTH-1:0] next;
    tmp = s;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      fb = tmp[POLY_LENGTH - 1] ^ tmp[POLY_TAP - 1];
      next = {fb, tmp[POLY_LENGTH - 1:1]};
      tmp = next;
    end
    prbs_advance = tmp;
  endfunction
  
  logic [POLY_LENGTH-1:0] ones_poly;
  logic [WIDTH-1:0] ones_word;
  logic [WIDTH-1:0] expected_word;
  logic [POLY_LENGTH-1:0] next_state;
  // synchronous active-high reset
  // PRBS state register (LFSR).
  logic [POLY_LENGTH-1:0] prbs_state;
  // convenience all-ones constants sized to parameters
  assign ones_poly = POLY_LENGTH'(~0);
  assign ones_word = WIDTH'(~0);
  /// Compute WIDTH output bits by stepping the LFSR WIDTH times.
  /// Advance the LFSR state by WIDTH steps and return the resulting state.
  // combinational views derived from current state
  assign expected_word = prbs_word(prbs_state);
  assign next_state = prbs_advance(prbs_state);
  always_ff @(posedge clk) begin
    if (rst) begin
      // synchronous reset: state and output set to all ones
      prbs_state <= ones_poly;
      data_out <= ones_word;
    end else begin
      // update state and produce output depending on mode
      prbs_state <= next_state;
      if (CHECK_MODE == 0) begin
        // generator mode: emit generated PRBS pattern
        data_out <= expected_word;
      end else begin
        // checker mode: XOR incoming data with expected pattern; non-zero -> error
        data_out <= data_in ^ expected_word;
      end
    end
  end

endmodule

