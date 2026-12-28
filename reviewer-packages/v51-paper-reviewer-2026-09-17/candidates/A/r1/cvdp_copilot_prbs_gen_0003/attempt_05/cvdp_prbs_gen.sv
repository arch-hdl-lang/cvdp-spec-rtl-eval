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

  // mode: 0 = generator, 1 = checker
  // synchronous active-high reset as specified
  // 1-cycle registered output to reflect synchronous latency
  // LFSR state register
  logic [POLY_LENGTH-1:0] lfsr;
  // combinational intermediates: gen_out and next_lfsr
  logic [WIDTH-1:0] gen_out;
  logic [POLY_LENGTH-1:0] next_lfsr;
  // vector of per-stage registers, element 0..WIDTH (unpacked to allow runtime indexing)
  logic [POLY_LENGTH-1:0] s [WIDTH + 1-1:0];
  // compute stages with a comb + for-loop
  // emit bits in generation order into increasing index i; map directly so
  // data_out assignment below preserves the per-bit position expected by tests
  // shift right and insert feedback at MSB (feedback = MSB ^ tap)
  // comparator / output selection
  logic [WIDTH-1:0] cmp_out;
  always_comb begin
    s[0] = lfsr;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      gen_out[i] = s[i][POLY_LENGTH - 1];
      s[i + 1] = {s[i][POLY_LENGTH - 1] ^ s[i][POLY_TAP - 1], s[i][POLY_LENGTH - 1:1]};
    end
    next_lfsr = s[WIDTH];
  end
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

