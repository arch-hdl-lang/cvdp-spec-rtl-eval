//! ---
//! spec_md: doc/specs/nbit_swizzling.md
//! tags: [swizzle, bit-reverse, combinational]
//! ---
//!
//! Combinational selectable n-bit swizzling unit. Reverses bits across the whole word
//! or within sub-sections according to `sel` (0: full, 1: halves, 2: quarters, 3: eighths).
/// Combinational unit that selectively reverses bits within the input word according to `sel`.
module nbit_swizzling #(
  parameter int DATA_WIDTH = 64
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  // Ports
  //! Inner notes: DATA_WIDTH must be >=16 and a multiple of 8. The module is purely combinational.
  // Working wires
  logic [DATA_WIDTH-1:0] out_w;
  logic [31:0] sections_w;
  logic [31:0] section_width_w;
  // Map sel -> number of sections (1,2,4,8). Provide a wildcard default to avoid X-driven unassigned paths.
  // section width in bits (DATA_WIDTH is a const param so division yields integer for allowed widths)
  // Build output bit-by-bit. The loop is unrolled at compile-time; each iteration computes
  // the source bit index inside the selected section and assigns the corresponding bit.
  // drive output port from recomposed word
  assign data_out = out_w;
  always_comb begin
    case (sel)
      0: begin
        sections_w = 1;
      end
      1: begin
        sections_w = 2;
      end
      2: begin
        sections_w = 4;
      end
      3: begin
        sections_w = 8;
      end
      default: begin
        sections_w = 1;
      end
    endcase
    section_width_w = DATA_WIDTH / sections_w;
    for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
      out_w[i] = data_in[(i / section_width_w) * section_width_w + ((section_width_w - 1) - i % section_width_w)];
    end
  end

endmodule

