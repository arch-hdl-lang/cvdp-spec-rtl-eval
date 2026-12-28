/// nbit_swizzling.arch
/// Combinational module that performs selective bit-reversal of DATA_WIDTH-wide input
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

  // local chunk widths derived from DATA_WIDTH
  always_comb begin
    // assign default to avoid latches
    data_out = data_in;
    unique if (sel == 0) begin
      // reverse entire vector
      for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
        data_out[i] = data_in[(DATA_WIDTH - 1) - i];
      end
    end else if (sel == 1) begin
      // two equal halves, reverse each half independently
      for (int chunk = 0; chunk <= 1; chunk++) begin
        for (int j = 0; j <= HALF - 1; j++) begin
          // destination and source indices computed from chunk and j
          data_out[chunk * HALF + j] = data_in[chunk * HALF + ((HALF - 1) - j)];
        end
      end
    end else if (sel == 2) begin
      // four equal sections, reverse each section
      for (int chunk = 0; chunk <= 3; chunk++) begin
        for (int j = 0; j <= QUARTER - 1; j++) begin
          data_out[chunk * QUARTER + j] = data_in[chunk * QUARTER + ((QUARTER - 1) - j)];
        end
      end
    end else if (sel == 3) begin
      // eight equal sections, reverse each section
      for (int chunk = 0; chunk <= 7; chunk++) begin
        for (int j = 0; j <= EIGHTH - 1; j++) begin
          data_out[chunk * EIGHTH + j] = data_in[chunk * EIGHTH + ((EIGHTH - 1) - j)];
        end
      end
    end
  end

endmodule

