//! ---
//! spec_md: doc/specs/nbit_swizzling.md
//! tags: [swizzle, bit-reverse, combinational]
//! refs:
//! ---
//!
//! nbit_swizzling: Parameterized combinational bit-reversal/swizzle unit.
/// nbit_swizzling
///
/// Combinational unit that selectively reverses bits within the input word
/// according to `sel` (0: full reverse, 1: per-half, 2: per-quarter, 3: per-eighth).
module nbit_swizzling #(
  parameter int DATA_WIDTH = 64,
  localparam int HALF = DATA_WIDTH / 2,
  localparam int QUAD = DATA_WIDTH / 4,
  localparam int OCT = DATA_WIDTH / 8
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  // Interface
  // Local compile-time section sizes (derived from DATA_WIDTH param)
  always_comb begin
    // For each output bit compute its source index depending on `sel`.
    for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
      data_out[i] = sel == 0 ? data_in[(DATA_WIDTH - 1) - i] : sel == 1 ? data_in[(i / HALF) * HALF + ((HALF - 1) - i % HALF)] : sel == 2 ? data_in[(i / QUAD) * QUAD + ((QUAD - 1) - i % QUAD)] : sel == 3 ? data_in[(i / OCT) * OCT + ((OCT - 1) - i % OCT)] : data_in[i];
    end
  end

endmodule

