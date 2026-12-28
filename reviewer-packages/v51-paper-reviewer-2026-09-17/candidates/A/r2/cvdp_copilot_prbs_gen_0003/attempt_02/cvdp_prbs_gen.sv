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

  logic [0:0] fb;
  logic [POLY_LENGTH-1:0] next_prbs;
  // Parameters
  // 0 = generator, 1 = checker
  // LFSR length (stages)
  // tap position (1-based index)
  // data bus width
  // Ports
  // synchronous active-high reset
  // PRBS state register (LFSR)
  logic [POLY_LENGTH-1:0] prbs;
  // registered output backing (explicit register to hold output with one-cycle latency)
  logic [WIDTH-1:0] data_out_r;
  assign data_out = data_out_r;
  // next-state and feedback computation (combinational helpers)
  assign fb = prbs[POLY_LENGTH - 1] ^ prbs[POLY_TAP - 1];
  assign next_prbs = {fb, prbs[POLY_LENGTH - 1:1]};
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out_r <= ~WIDTH'(0);
      prbs <= ~POLY_LENGTH'(0);
    end else begin
      if (rst) begin
        // synchronous reset: initialize PRBS and output to all ones
        prbs <= ~POLY_LENGTH'(0);
        data_out_r <= ~WIDTH'(0);
      end else if (CHECK_MODE == 0) begin
        // Generator mode: advance LFSR by one step and emit the new PRBS lower WIDTH bits
        prbs <= next_prbs;
        data_out_r <= next_prbs[WIDTH - 1:0];
      end else begin
        // Checker mode: generate expected next PRBS, compare with incoming data, then load data into PRBS
        data_out_r <= data_in ^ next_prbs[WIDTH - 1:0];
        prbs <= POLY_LENGTH'(data_in);
      end
    end
  end

endmodule

