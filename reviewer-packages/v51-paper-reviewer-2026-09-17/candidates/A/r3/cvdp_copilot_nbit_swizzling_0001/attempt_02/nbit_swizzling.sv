//! ---
//! spec_md: doc/specs/nbit_swizzling.md
//! tags: [swizzle, bit-reverse, combinational]
//! ---
//!
//! Combinational selectable n-bit swizzling unit. Reverses bits across the whole word
//! or within sub-sections according to `sel` (0: full, 1: halves, 2: quarters, 3: eighths).
/// Combinational unit that selectively reverses bits within the input word according to `sel`.
module nbit_swizzling #(
  parameter int DATA_WIDTH = 64,
  localparam int BYTES = DATA_WIDTH / 8,
  localparam int BYTES2 = BYTES / 2,
  localparam int BYTES4 = BYTES / 4,
  localparam int BYTES8 = BYTES / 8
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  function automatic logic [7:0] reverse8(input logic [7:0] b);
    reverse8 = {b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7]};
  endfunction
  
  // Ports
  //! Inner notes: DATA_WIDTH must be >=16 and a multiple of 8. The module is purely combinational.
  // Local params
  // Helper: reverse bits in a single byte
  // Wires for byte-level working storage
  logic [BYTES-1:0] [7:0] out_bytes;
  logic [DATA_WIDTH-1:0] out_w;
  // intermediate helpers
  logic [3:0] sections_w;
  logic [15:0] bytes_per_section_w;
  logic [DATA_WIDTH-1:0] tmp_w;
  // Pure-combinational implementation that avoids variable part-selects
  // Number of sections = 1 << sel (sel: 0=>1,1=>2,2=>4,3=>8)
  // number of sections: map sel->[1,2,4,8] without resizing/shifts
  // bytes per section (runtime when sel varies)
  // Build each output byte by selecting the corresponding input byte
  // within the reversed sub-section, then bit-reverse that byte.
  // compute source byte index and extract in one expression to avoid
  // declaring per-iteration lets inside comb
  // Recompose output word by shifting bytes into place
  // widen the byte and shift into the proper byte lane
  // drive output port from recomposed word
  assign data_out = out_w;
  always_comb begin
    unique case (sel)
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
    endcase
    bytes_per_section_w = BYTES / sections_w;
    for (int i = 0; i <= BYTES - 1; i++) begin
      out_bytes[i] = reverse8(data_in >> ((i / bytes_per_section_w) * bytes_per_section_w + ((bytes_per_section_w - 1) - i % bytes_per_section_w)) * 8 & 255);
    end
    tmp_w = 0;
    for (int i = 0; i <= BYTES - 1; i++) begin
      tmp_w = tmp_w | DATA_WIDTH'(out_bytes[i]) << i * 8;
    end
    out_w = tmp_w;
  end

endmodule

