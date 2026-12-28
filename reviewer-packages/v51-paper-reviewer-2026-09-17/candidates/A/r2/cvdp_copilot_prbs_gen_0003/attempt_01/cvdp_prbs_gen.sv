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
  // PRBS state register (LFSR)
  logic [POLY_LENGTH-1:0] prbs;
  // registered output backing (explicit register to hold output with one-cycle latency)
  logic [WIDTH-1:0] data_out_r;
  assign data_out = data_out_r;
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
        // Generator mode: advance LFSR by one step and emit current PRBS lower WIDTH bits
        prbs <= {prbs[POLY_LENGTH - 1] ^ prbs[POLY_TAP - 1], prbs[POLY_LENGTH - 1:1]};
        // output reflects the pre-update PRBS state (one-cycle visible semantics)
        data_out_r <= prbs[WIDTH - 1:0];
      end else begin
        // Checker mode: compare incoming data with locally generated PRBS (current state)
        data_out_r <= data_in ^ prbs[WIDTH - 1:0];
        // load incoming data into PRBS registers for subsequent checking (parallel load)
        prbs <= POLY_LENGTH'(data_in);
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_bitsel_0: assert property (@(posedge clk) disable iff (rst) (((!(rst)) && (CHECK_MODE == 0)) |-> (int'(POLY_LENGTH - 1) < (POLY_LENGTH))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_prbs_gen._auto_bound_bitsel_0");
  _auto_bound_bitsel_1: assert property (@(posedge clk) disable iff (rst) (((!(rst)) && (CHECK_MODE == 0)) |-> (int'(POLY_TAP - 1) < (POLY_LENGTH))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_prbs_gen._auto_bound_bitsel_1");
  // synopsys translate_on

endmodule

