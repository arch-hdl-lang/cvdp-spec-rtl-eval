module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3,
  localparam int HALF_N = N / 2,
  localparam int OUT_ENTRIES = N + HALF_N,
  localparam int OUT_TOTAL_W = OUT_ENTRIES * OUT_WIDTH,
  localparam int AVG_W = OUT_WIDTH + 1
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic signed [OUT_TOTAL_W-1:0] I,
  output logic signed [OUT_TOTAL_W-1:0] Q
);

  // derived locals
  // intermediate storage
  logic signed [N-1:0] [OUT_WIDTH-1:0] mappedI;
  logic signed [N-1:0] [OUT_WIDTH-1:0] mappedQ;
  // interpolated sums/averages need one extra bit to hold the sum
  logic signed [HALF_N-1:0] [AVG_W-1:0] interpI;
  logic signed [HALF_N-1:0] [AVG_W-1:0] interpQ;
  logic signed [OUT_TOTAL_W-1:0] packedI;
  logic signed [OUT_TOTAL_W-1:0] packedQ;
  always_comb begin
    // map each 4-bit symbol into I/Q signed levels {-3, -1, 1, 3}
    for (int i = 0; i <= N - 1; i++) begin
      // MSBs -> I mapping (symbol[3:2]) -- extract 2-bit slice so match covers 0..3
      unique case (bits[i * IN_WIDTH + 2 +: 2])
        0: begin
          mappedI[i] = -3;
        end
        1: begin
          mappedI[i] = -1;
        end
        2: begin
          mappedI[i] = 1;
        end
        3: begin
          mappedI[i] = 3;
        end
      endcase
      // LSBs -> Q mapping (low 2 bits)
      unique case (bits[i * IN_WIDTH +: 2])
        0: begin
          mappedQ[i] = -3;
        end
        1: begin
          mappedQ[i] = -1;
        end
        2: begin
          mappedQ[i] = 1;
        end
        3: begin
          mappedQ[i] = 3;
        end
      endcase
    end
    // compute interpolated values (mean of each adjacent pair)
    for (int p = 0; p <= HALF_N - 1; p++) begin
      // compute average of adjacent mapped samples using an explicit wider sum
      interpI[p] = AVG_W'($signed(mappedI[2 * p])) + AVG_W'($signed(mappedI[2 * p + 1])) >>> 1;
      interpQ[p] = AVG_W'($signed(mappedQ[2 * p])) + AVG_W'($signed(mappedQ[2 * p + 1])) >>> 1;
    end
    // pack outputs in order: sym0, interp01, sym1, sym2, interp23, sym3, ...
    for (int p = 0; p <= HALF_N - 1; p++) begin
      packedI[(3 * p + 0) * OUT_WIDTH +: OUT_WIDTH] = $signed(mappedI[2 * p]);
      packedQ[(3 * p + 0) * OUT_WIDTH +: OUT_WIDTH] = $signed(mappedQ[2 * p]);
      // avg is AVG_W bits; shrink to OUT_WIDTH for packing
      packedI[(3 * p + 1) * OUT_WIDTH +: OUT_WIDTH] = OUT_WIDTH'($signed(interpI[p]));
      packedQ[(3 * p + 1) * OUT_WIDTH +: OUT_WIDTH] = OUT_WIDTH'($signed(interpQ[p]));
      packedI[(3 * p + 2) * OUT_WIDTH +: OUT_WIDTH] = $signed(mappedI[2 * p + 1]);
      packedQ[(3 * p + 2) * OUT_WIDTH +: OUT_WIDTH] = $signed(mappedQ[2 * p + 1]);
    end
    // drive outputs
    I = packedI;
    Q = packedQ;
  end

endmodule

