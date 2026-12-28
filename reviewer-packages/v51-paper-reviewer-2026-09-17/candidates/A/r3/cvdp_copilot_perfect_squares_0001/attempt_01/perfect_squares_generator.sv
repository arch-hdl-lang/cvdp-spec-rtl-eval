//! ---
//! spec_md: doc/specs/perfect_squares_generator.md
//! tags: [sequence, squares, saturation]
//! ---
//!
//! perfect_squares_generator: produces successive perfect squares (1,4,9,16,...) each
//! clock edge. Saturates at 32'hFFFFFFFF on overflow.
/// Perfect squares generator (lane A).
///
/// Emits successive squares starting at 1. Uses an internal base counter and incremental
/// update (add next odd number). Saturates output at 32'hFFFFFFFF when the next
/// square would overflow 32 bits.
module perfect_squares_generator #(
  localparam int N_W = 16
) (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [32:0] inc_33;
  logic [32:0] curr_33;
  logic [32:0] sum_33;
  logic will_overflow;
  // 1-cycle registered output, resets to 1
  // Width required for base n: floor(sqrt(0xFFFFFFFF)) = 65535 -> 16 bits
  // base n (1,2,3,...). Initialize to 1 on reset so first output after reset is 1.
  logic [N_W-1:0] n_r;
  // combinational helpers (sample current registers/ports)
  assign inc_33 = ((33 > 2 ? 33 : 2) > 1 ? (33 > 2 ? 33 : 2) : 1)'((33 > 2 ? 33 : 2)'(33'($unsigned(n_r)) * 2) + 1);
  assign curr_33 = 33'($unsigned(sqr_o));
  assign sum_33 = 33'(curr_33 + inc_33);
  assign will_overflow = sqr_o == 32'd4294967295 || sum_33[32] == 1;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      n_r <= 1;
      sqr_o <= 1;
    end else begin
      if (will_overflow) begin
        // saturate and hold base counter
        sqr_o <= 32'd4294967295;
        n_r <= n_r;
      end else begin
        // update output to next square and increment base
        sqr_o <= 32'(sum_33);
        n_r <= (N_W > 1 ? N_W : 1)'(n_r + 1);
      end
    end
  end

endmodule

