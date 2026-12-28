//! ---
//! spec_md: doc/specs/cvdp_prbs_gen.md
//! tags: [prbs, lfsr, checker, generator]
//! ---
//!
//! CVDP PRBS generator/checker: parameterizable LFSR-based PRBS generator and checker.
/// PRBS generator/checker top-level module.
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

  // Parameters
  // 0 = generator, 1 = checker
  // LFSR length (stages)
  // tap position (1-based index)
  // data bus width
  // Ports
  // synchronous active-high reset
  /// Internal PRBS state register (LFSR)
  logic [POLY_LENGTH-1:0] prbs;
  // registered output backing (one-cycle latency)
  logic [WIDTH-1:0] data_out_r;
  assign data_out = data_out_r;
  // Workspace temporary for combinational multi-step PRBS generation
  logic [WIDTH-1:0] gen_bits;
  logic [0:0] fb;
  logic [POLY_LENGTH-1:0] prev_state;
  logic [POLY_LENGTH-1:0] next_state;
  // Build the WIDTH-step PRBS evolution combinationally from current prbs.
  always_comb begin
    // initialize predecessor state
    prev_state = prbs;
    // accumulator for generated bits (LSB-first construction)
    gen_bits = 0;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      // feedback is XOR of MSB and tap bit
      fb = 1'(prev_state >> POLY_LENGTH - 1) ^ 1'(prev_state >> POLY_TAP - 1);
      // build next_state by shifting left and inserting fb at LSB
      next_state = prev_state << 1 | POLY_LENGTH'(fb);
      // collect the new LSB of next_state as the generated serial bit for this step,
      // and pack it LSB-first into gen_bits so the first serial bit occupies bit 0
      gen_bits = gen_bits | WIDTH'(next_state[0]) << i;
      // advance working state
      prev_state = next_state;
    end
  end
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out_r <= ~WIDTH'(0);
      prbs <= ~POLY_LENGTH'(0);
    end else begin
      // Normal (non-reset) sequential behaviour; resets are handled by the
      // reg ... reset declarations above (outer reset guard generated automatically).
      if (CHECK_MODE == 0) begin
        // Generator mode: advance PRBS by WIDTH steps and emit the generated WIDTH bits
        prbs <= prev_state;
        // prev_state after WIDTH steps is the new PRBS
        data_out_r <= gen_bits;
      end else begin
        // Checker mode: generate expected WIDTH-bit pattern from local PRBS and compare with incoming data
        data_out_r <= data_in ^ gen_bits;
        // load incoming data into PRBS state: align data_in LSB with PRBS LSB
        prbs <= POLY_LENGTH'(data_in);
      end
    end
  end

endmodule

