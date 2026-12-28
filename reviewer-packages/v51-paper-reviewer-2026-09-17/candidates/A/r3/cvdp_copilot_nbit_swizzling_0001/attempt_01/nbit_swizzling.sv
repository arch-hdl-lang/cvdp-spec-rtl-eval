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
  // Wires for byte decomposition and recomposition
  logic [BYTES-1:0] [7:0] in_bytes;
  logic [BYTES-1:0] [7:0] out_bytes;
  logic [DATA_WIDTH-1:0] out_w;
  // Decompose input into bytes
  // Default passthrough
  // Apply selected swizzle
  // Full-word reverse: reverse byte order and bits within each byte
  // Two segments (halves)
  // Four segments (quarters)
  // Eight segments (eighths)
  // Recompose bytes into output word
  // Assign using part-selects
  // Drive output
  assign data_out = out_w;
  always_comb begin
    for (int i = 0; i <= BYTES - 1; i++) begin
      in_bytes[i] = data_in[i * 8 +: 8];
    end
    for (int i = 0; i <= BYTES - 1; i++) begin
      out_bytes[i] = in_bytes[i];
    end
    unique case (sel)
      0: begin
        for (int i = 0; i <= BYTES - 1; i++) begin
          out_bytes[i] = reverse8(in_bytes[(BYTES - 1) - i]);
        end
      end
      1: begin
        for (int s = 0; s <= 1; s++) begin
          for (int j = 0; j <= BYTES2 - 1; j++) begin
            out_bytes[s * BYTES2 + j] = reverse8(in_bytes[s * BYTES2 + ((BYTES2 - 1) - j)]);
          end
        end
      end
      2: begin
        for (int s = 0; s <= 3; s++) begin
          for (int j = 0; j <= BYTES4 - 1; j++) begin
            out_bytes[s * BYTES4 + j] = reverse8(in_bytes[s * BYTES4 + ((BYTES4 - 1) - j)]);
          end
        end
      end
      3: begin
        for (int s = 0; s <= 7; s++) begin
          for (int j = 0; j <= BYTES8 - 1; j++) begin
            out_bytes[s * BYTES8 + j] = reverse8(in_bytes[s * BYTES8 + ((BYTES8 - 1) - j)]);
          end
        end
      end
    endcase
    for (int i = 0; i <= BYTES - 1; i++) begin
      out_w[i * 8 +: 8] = out_bytes[i];
    end
  end

endmodule

