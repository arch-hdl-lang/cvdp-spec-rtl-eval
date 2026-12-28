//! ---
//! spec_md: doc/specs/perfect_squares_generator.md
//! tags: [sequence, squares, saturation]
//! refs:
//!   - "cvdp_copilot_perfect_squares_0001"
//! ---
//!
//! Generates a 32-bit sequence of perfect squares starting at 1; saturates at 0xFFFFFFFF on overflow.
/// Perfect-squares sequence generator.
///
/// Emits successive perfect squares (1,4,9,16,...) on each rising clock edge. Uses the
/// incremental difference property (next = curr + 2*k + 1) and saturates the output at 32'hFFFFFFFF
/// when the next value would overflow.
module perfect_squares_generator (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [31:0] curr_sqr;
  logic [17:0] k_sum;
  logic [17:0] k_term;
  logic [32:0] curr_ext;
  logic [32:0] kterm_ext;
  logic [33:0] next_wide;
  // internal base counter: k starts at 1; width chosen to cover sqrt(2^32) (~65536)
  logic [16:0] k;
  // combinational helpers (wires) computed from current state; declared at module scope
  assign curr_sqr = sqr_o;
  // compute 2*k + 1 without using shift (helps LRM/Verilator width rules)
  assign k_sum = k + k;
  assign k_term = (18 > 1 ? 18 : 1)'(k_sum + 1);
  // widen to 33 bits to sum with 32-bit current square and detect overflow
  assign curr_ext = 33'($unsigned(curr_sqr));
  assign kterm_ext = 33'($unsigned(k_term));
  // sum of two 33-bit values can be 34 bits
  assign next_wide = curr_ext + kterm_ext;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      k <= 1;
      sqr_o <= 1;
    end else begin
      if (reset) begin
        k <= 1;
        sqr_o <= 1;
      end else if (curr_sqr == 'hFFFFFFFF) begin
        // if already saturated, hold the saturated value
        sqr_o <= 'hFFFFFFFF;
      end else if (next_wide[33] == 1 || next_wide[32] == 1) begin
        // detect overflow by checking the top extra bit(s) of the wide sum
        sqr_o <= 'hFFFFFFFF;
      end else begin
        sqr_o <= 32'(next_wide);
        k <= (17 > 1 ? 17 : 1)'(k + 1);
      end
    end
  end

endmodule

