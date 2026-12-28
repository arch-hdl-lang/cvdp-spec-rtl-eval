module cvdp_prbs_gen #(
  parameter int CHECK_MODE = 0,
  parameter int POLY_LENGTH = 31,
  parameter int POLY_TAP = 3,
  parameter int WIDTH = 16,
  localparam int POLY_HI = POLY_LENGTH - 1,
  localparam int TAP_IDX = POLY_TAP - 1
) (
  input logic clk,
  input logic rst,
  input logic [WIDTH-1:0] data_in,
  output logic [WIDTH-1:0] data_out
);

  // reset to all ones using bitwise complement of zero
  // Internal PRBS state: POLY_LENGTH stages, reset to all ones
  logic [POLY_LENGTH-1:0] prbs_r;
  // Local constants for indexing
  // Combinational generation of WIDTH successive PRBS bits (parallel output)
  logic [WIDTH-1:0] gen_bits;
  // iterative combinational walker: cur holds the evolving PRBS state
  logic [POLY_LENGTH-1:0] cur;
  // temporary feedback bit per step
  logic [0:0] fb;
  logic [POLY_LENGTH-1:0] final_state;
  always_comb begin
    cur = prbs_r;
    for (int i = 0; i <= WIDTH - 1; i++) begin
      // compute feedback (new MSB) from the configured taps
      fb = cur[POLY_HI] ^ cur[TAP_IDX];
      // pack generated bits MSB-first: tests expect the sequence of
      // feedback/new-MSB values produced on each LFSR step
      gen_bits[(WIDTH - 1) - i] = fb;
      // step the LFSR: insert fb at MSB, shift right
      cur = {fb, cur[POLY_HI:1]};
    end
    final_state = cur;
  end
  // Sequential update: synchronous reset, update PRBS state and registered output
  // The reset is declared on the regs/port above; do not duplicate the guard.
  always_ff @(posedge clk) begin
    if (rst) begin
      data_out <= ~WIDTH'(0);
      prbs_r <= ~POLY_LENGTH'(0);
    end else begin
      // advance the PRBS by WIDTH shifts and present the parallel bits
      prbs_r <= final_state;
      if (CHECK_MODE == 0) begin
        // generator mode: output generated PRBS vector
        data_out <= gen_bits;
      end else begin
        // checker mode: compare incoming data with expected PRBS; non-zero => error
        data_out <= data_in ^ gen_bits;
      end
    end
  end

endmodule

