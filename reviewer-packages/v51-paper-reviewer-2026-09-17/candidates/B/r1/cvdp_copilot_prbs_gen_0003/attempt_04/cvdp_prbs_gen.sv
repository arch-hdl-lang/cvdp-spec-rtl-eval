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
  // Task to compute next LFSR states after WIDTH steps, the generated
  // feedback vector (gen) and, for checker mode, the error vector (err)
  // and the next state when loading incoming bits. The vectors are
  // produced MSB-first: gen[WIDTH-1] is the first feedback bit.
  task automatic compute_prbs_steps(
    input  logic [POLY_LENGTH-1:0] state,
    input  logic [WIDTH-1:0]       in_vec,      // incoming parallel bus
    output logic [POLY_LENGTH-1:0] next_state_gen, // next state if shifted by fb
    output logic [POLY_LENGTH-1:0] next_state_load, // next state if shifted by incoming bits
    output logic [WIDTH-1:0]       gen,         // generated feedback bits
    output logic [WIDTH-1:0]       err          // error bits (in_vec ^ gen)
  );
    logic [POLY_LENGTH-1:0] tmpf;
    logic [POLY_LENGTH-1:0] load_tmp;
    logic fb_local;
    logic in_bit;
    tmpf = state;
    load_tmp = state;
    gen = {WIDTH{1'b0}};
    err = {WIDTH{1'b0}};
    for (int j = 0; j < WIDTH; j++) begin
      // produce feedback from current tmpf (msb xor tap)
      fb_local = tmpf[POLY_LENGTH-1] ^ tmpf[POLY_TAP-1];
      // next state when shifting in the feedback bit
      tmpf = {fb_local, tmpf[POLY_LENGTH-1:1]};
      // incoming bit for this time-step (MSB-first mapping)
      in_bit = in_vec[WIDTH-1-j];
      // next state when shifting in the received bit (for checker)
      load_tmp = {in_bit, load_tmp[POLY_LENGTH-1:1]};
      // record generated feedback and error (incoming vs expected)
      gen[WIDTH-1-j] = fb_local;
      err[WIDTH-1-j] = in_bit ^ fb_local;
    end
    next_state_gen = tmpf;
    next_state_load = load_tmp;
  endtask

  always_ff @(posedge clk) begin
    if (rst) begin
      lfsr_reg <= {POLY_LENGTH{1'b1}};
      out_reg <= {WIDTH{1'b1}};
    end else begin
      logic [POLY_LENGTH-1:0] next_lfsr_gen, next_lfsr_load;
      logic [WIDTH-1:0] genv, errv;
      compute_prbs_steps(lfsr_reg, data_in, next_lfsr_gen, next_lfsr_load, genv, errv);
      if (CHECK_MODE == 0) begin
        lfsr_reg <= next_lfsr_gen;
        out_reg <= genv;
      end else begin
        // In checker mode shift the LFSR with the incoming bits so the
        // checker stays synchronized with the received stream.
        lfsr_reg <= next_lfsr_load;
        out_reg <= errv;
      end
    end
  end

endmodule
