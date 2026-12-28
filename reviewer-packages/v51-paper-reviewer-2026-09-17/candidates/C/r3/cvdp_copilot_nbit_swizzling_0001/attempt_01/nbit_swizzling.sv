module nbit_swizzling #(
  parameter int DATA_WIDTH = 64
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  // Combinational bit-swizzling: reverse bits at varying granularities.
  logic [DATA_WIDTH-1:0] tmp;
  always_comb begin
    // default passthrough
    for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
      tmp[i] = data_in[i];
    end
    unique case (sel)
      0: begin
        // full-bit reversal
        for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
          tmp[i] = data_in[(DATA_WIDTH - 1) - i];
        end
      end
      1: begin
        // divide into 2 chunks, reverse bits inside each chunk
        for (int c = 0; c <= 1; c++) begin
          for (int b = 0; b <= DATA_WIDTH / 2 - 1; b++) begin
            tmp[c * (DATA_WIDTH / 2) + b] = data_in[c * (DATA_WIDTH / 2) + ((DATA_WIDTH / 2 - 1) - b)];
          end
        end
      end
      2: begin
        // divide into 4 chunks, reverse bits inside each chunk
        for (int c = 0; c <= 3; c++) begin
          for (int b = 0; b <= DATA_WIDTH / 4 - 1; b++) begin
            tmp[c * (DATA_WIDTH / 4) + b] = data_in[c * (DATA_WIDTH / 4) + ((DATA_WIDTH / 4 - 1) - b)];
          end
        end
      end
      3: begin
        // divide into 8 chunks, reverse bits inside each chunk
        for (int c = 0; c <= 7; c++) begin
          for (int b = 0; b <= DATA_WIDTH / 8 - 1; b++) begin
            tmp[c * (DATA_WIDTH / 8) + b] = data_in[c * (DATA_WIDTH / 8) + ((DATA_WIDTH / 8 - 1) - b)];
          end
        end
      end
      default: begin
        // safe default: passthrough (already assigned above)
        tmp = tmp;
      end
    endcase
    data_out = tmp;
  end

endmodule

