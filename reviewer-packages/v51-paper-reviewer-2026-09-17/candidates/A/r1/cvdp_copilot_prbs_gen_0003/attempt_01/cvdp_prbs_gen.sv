//! ---
//! spec_md: doc/specs/cvdp_prbs_gen.md
//! tags: [prbs, lfsr, checker]
//! ---
//!
//! Configurable PRBS generator/checker. Parameterizable polynomial length and tap;
//! outputs WIDTH bits per cycle by advancing the LFSR WIDTH steps combinationally
/// PRBS generator/checker (parallel WIDTH-bit per-cycle output)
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

  function automatic logic [POLY_LENGTH + WIDTH-1:0] expand_lfsr(input logic [POLY_LENGTH-1:0] cur);
    logic [WIDTH + 1-1:0] [POLY_LENGTH-1:0] s;
    logic [WIDTH-1:0] out;
    logic fb;
    s = 0;
    out = 0;
    s[0] = cur;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      out[i] = s[i][0];
      fb = s[i][POLY_LENGTH - 1] ^ s[i][POLY_TAP - 1];
      s[i + 1] = {fb, s[i][POLY_LENGTH - 1:1]};
    end
    expand_lfsr = {s[WIDTH], out};
  endfunction
  
  logic [POLY_LENGTH + WIDTH-1:0] packed_out;
  logic [WIDTH-1:0] gen_out;
  logic [POLY_LENGTH-1:0] next_lfsr;
  // mode: 0 = generator, 1 = checker
  // synchronous active-high reset as specified
  // 1-cycle registered output to reflect synchronous latency
  // LFSR state register
  logic [POLY_LENGTH-1:0] lfsr;
  // helper function: simulate WIDTH shifts and return {next_lfsr, gen_out}
  // ladder of intermediate states
  // output bit = current LFSR bit 0 (LSB)
  // call helper to get packed result
  assign packed_out = expand_lfsr(lfsr);
  // unpacked combinational outputs
  assign gen_out = packed_out[WIDTH - 1:0];
  assign next_lfsr = packed_out[WIDTH +: POLY_LENGTH];
  // comparator / output selection
  logic [WIDTH-1:0] cmp_out;
  always_comb begin
    if (CHECK_MODE == 0) begin
      // generator mode: output generated pattern
      cmp_out = gen_out;
    end else begin
      // checker mode: XOR incoming data with expected PRBS to flag bit errors
      cmp_out = data_in ^ gen_out;
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      // synchronous reset: set LFSR and output to all ones as specified
      // build all-ones constant and resize to POLY_LENGTH / WIDTH
      lfsr <= POLY_LENGTH'((1 << POLY_LENGTH) - 1);
      data_out <= WIDTH'((1 << WIDTH) - 1);
    end else begin
      // advance LFSR by WIDTH steps (combinationally computed above)
      lfsr <= next_lfsr;
      // register the output (one-cycle latency)
      data_out <= cmp_out;
    end
  end

endmodule

