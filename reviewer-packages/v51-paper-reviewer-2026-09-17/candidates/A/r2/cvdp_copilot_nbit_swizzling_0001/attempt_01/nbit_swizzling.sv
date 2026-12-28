//! ---
//! spec_md: doc/specs/nbit_swizzling.md
//! tags: [swizzle, bit_reverse, combinational]
//! ---
//!
//! nbit_swizzling: parameterized combinational bit-swizzle unit. Reverses
//! bits at whole-stream, half, quarter, or eighth granularity depending on sel.
/// nbit_swizzling — combinational selective bit-reversal.
module nbit_swizzling #(
  parameter int DATA_WIDTH = 64,
  localparam int HALF = DATA_WIDTH / 2,
  localparam int QUARTER = DATA_WIDTH / 4,
  localparam int EIGHTH = DATA_WIDTH / 8
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  // local derived sizes (compile-time)
  // Intermediate combinational net driven by a comb block.
  logic [DATA_WIDTH-1:0] out_w;
  // Default: passthrough
  // reverse entire word
  // reverse each half independently
  // reverse each quarter independently
  // reverse each eighth independently
  // safety: passthrough (shouldn't occur for a 2-bit sel)
  // Drive the output port combinationally from out_w
  assign data_out = out_w;
  always_comb begin
    case (sel)
      0: begin
        for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
          out_w[i] = data_in[(DATA_WIDTH - 1) - i];
        end
      end
      1: begin
        for (int s = 0; s <= 1; s++) begin
          for (int j = 0; j <= HALF - 1; j++) begin
            out_w[s * HALF + j] = data_in[s * HALF + ((HALF - 1) - j)];
          end
        end
      end
      2: begin
        for (int s = 0; s <= 3; s++) begin
          for (int j = 0; j <= QUARTER - 1; j++) begin
            out_w[s * QUARTER + j] = data_in[s * QUARTER + ((QUARTER - 1) - j)];
          end
        end
      end
      3: begin
        for (int s = 0; s <= 7; s++) begin
          for (int j = 0; j <= EIGHTH - 1; j++) begin
            out_w[s * EIGHTH + j] = data_in[s * EIGHTH + ((EIGHTH - 1) - j)];
          end
        end
      end
      default: begin
        for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
          out_w[i] = data_in[i];
        end
      end
    endcase
  end

endmodule

