//! ---
//! spec_md: doc/specs/perfect_squares_generator.md
//! tags: [sequence, squares, arithmetic]
//! ---
//!
//! perfect_squares_generator: emits a stream of 32-bit perfect squares starting at 1.
/// Produces successive perfect squares (1,4,9,16,...) on each rising clock edge.
/// Uses an incremental delta (odd numbers) to step between squares and saturates at 32'hFFFFFFFF.
module perfect_squares_generator (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [32:0] cur_ext;
  logic [32:0] delta_ext;
  logic [31:0] max32;
  logic [32:0] max_ext;
  logic [31:0] limit32;
  logic [32:0] limit_ext;
  logic [32:0] next33;
  logic [31:0] next32;
  // Registered output, asynchronously reset to 1
  //! Internal state
  // Delta between consecutive squares: starts at 3 and increases by 2 each step
  logic [31:0] delta_r;
  // Once saturated, stop advancing
  logic saturated;
  // Combinational helpers (33-bit to detect overflow beyond 32 bits)
  assign cur_ext = 33'($unsigned(sqr_o));
  assign delta_ext = 33'($unsigned(delta_r));
  assign max32 = 4294967295;
  assign max_ext = 33'($unsigned(max32));
  // compute limit in 32-bit arithmetic then widen to 33-bit to avoid widening on subtraction
  assign limit32 = 32'(max32 - delta_r);
  assign limit_ext = 33'($unsigned(limit32));
  // if cur_ext > limit_ext, next would overflow
  assign next33 = 33'(cur_ext + delta_ext);
  // wrapping add, width 33
  assign next32 = 32'(next33);
  // On each clock edge (when not saturated) compute next = current + delta.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      delta_r <= 3;
      saturated <= 1'b0;
      sqr_o <= 1;
    end else begin
      if (!saturated) begin
        if (cur_ext > limit_ext) begin
          // saturate and stop advancing
          sqr_o <= 4294967295;
          saturated <= 1'b1;
        end else begin
          sqr_o <= next32;
          delta_r <= (32 > 2 ? 32 : 2)'(delta_r + 2);
        end
      end
    end
  end

endmodule

