// cvdp_prbs_gen.sv
// PRBS generator/checker per specification
module cvdp_prbs_gen #(
  parameter int CHECK_MODE = 0,
  parameter int POLY_LENGTH = 31,
  parameter int POLY_TAP = 3,
  parameter int WIDTH = 16
) (
  input  logic clk,
  input  logic rst, // synchronous active-high reset
  input  logic [WIDTH-1:0] data_in,
  output logic [WIDTH-1:0] data_out
);

  // Simple parameter checks
  initial begin
    if (POLY_LENGTH < 1) begin
      $error("POLY_LENGTH must be >= 1");
      $fatal(1);
    end
    if (POLY_TAP < 1 || POLY_TAP > POLY_LENGTH) begin
      $error("POLY_TAP must be in range 1..POLY_LENGTH");
      $fatal(1);
    end
    if (WIDTH < 1) begin
      $error("WIDTH must be >= 1");
      $fatal(1);
    end
  end

  // LFSR state
  logic [POLY_LENGTH-1:0] lfsr_reg;

  // Registers for outputs
  logic [WIDTH-1:0] out_reg;
  assign data_out = out_reg;

  // Synchronous behaviour
  // Temporary variables used in the sequential update
  // Task to compute next LFSR state after WIDTH steps and the generated vector
  task automatic compute_prbs_steps(
    input  logic [POLY_LENGTH-1:0] state,
    output logic [POLY_LENGTH-1:0] next_state,
    output logic [WIDTH-1:0] gen
  );
    logic [POLY_LENGTH-1:0] tmpf;
    logic fb_local;
    tmpf = state;
    gen = {WIDTH{1'b0}};
    for (int j = 0; j < WIDTH; j++) begin
      // produce bits MSB-first into the output vector so that gen[WIDTH-1]
      // is the first bit generated (time-ordered). The PRBS bit emitted
      // for each cycle is the new feedback bit inserted into the MSB of
      // the shift register (i.e. the next-state MSB). Emit fb_local so
      // the first generated bit after reset matches the expected test
      // vectors (feedback-driven output).
      fb_local = tmpf[POLY_LENGTH-1] ^ tmpf[POLY_TAP-1];
      tmpf = {fb_local, tmpf[POLY_LENGTH-1:1]};
      gen[WIDTH-1-j] = fb_local;
    end
    next_state = tmpf;
  endtask

  always_ff @(posedge clk) begin
    if (rst) begin
      lfsr_reg <= {POLY_LENGTH{1'b1}};
      out_reg <= {WIDTH{1'b1}};
    end else begin
      logic [POLY_LENGTH-1:0] next_lfsr;
      logic [WIDTH-1:0] genv;
      compute_prbs_steps(lfsr_reg, next_lfsr, genv);
      lfsr_reg <= next_lfsr;
      if (CHECK_MODE == 0) begin
        out_reg <= genv;
      end else begin
        out_reg <= data_in ^ genv;
      end
    end
  end

endmodule
