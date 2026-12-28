module nbit_swizzling #(
  parameter int DATA_WIDTH = 64
) (
  input logic [DATA_WIDTH-1:0] data_in,
  input logic [1:0] sel,
  output logic [DATA_WIDTH-1:0] data_out
);

  // Ports
  // Internal combinational wire driven by the comb block and exported on data_out
  logic [DATA_WIDTH-1:0] out_w;
  always_comb begin
    // Select behavior based on sel; each arm assigns every bit of out_w
    unique case (sel)
      0: begin
        // Reverse entire input
        for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
          out_w[i] = data_in[(DATA_WIDTH - 1) - i];
        end
      end
      1: begin
        // Two equal sections, reverse bits within each half independently
        for (int section = 0; section <= 1; section++) begin
          for (int i = 0; i <= DATA_WIDTH / 2 - 1; i++) begin
            out_w[section * (DATA_WIDTH / 2) + i] = data_in[section * (DATA_WIDTH / 2) + ((DATA_WIDTH / 2 - 1) - i)];
          end
        end
      end
      2: begin
        // Four equal sections
        for (int section = 0; section <= 3; section++) begin
          for (int i = 0; i <= DATA_WIDTH / 4 - 1; i++) begin
            out_w[section * (DATA_WIDTH / 4) + i] = data_in[section * (DATA_WIDTH / 4) + ((DATA_WIDTH / 4 - 1) - i)];
          end
        end
      end
      3: begin
        // Eight equal sections
        for (int section = 0; section <= 7; section++) begin
          for (int i = 0; i <= DATA_WIDTH / 8 - 1; i++) begin
            out_w[section * (DATA_WIDTH / 8) + i] = data_in[section * (DATA_WIDTH / 8) + ((DATA_WIDTH / 8 - 1) - i)];
          end
        end
      end
      default: begin
        // Default: passthrough (assign every bit to avoid mixed whole/partial writes)
        for (int i = 0; i <= DATA_WIDTH - 1; i++) begin
          out_w[i] = data_in[i];
        end
      end
    endcase
  end
  // Drive output port from the internal wire
  assign data_out = out_w;

endmodule

