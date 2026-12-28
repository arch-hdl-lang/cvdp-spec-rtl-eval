// signed_unsigned_comparator.sv
// Parameterized combinational comparator supporting signed and magnitude modes.
module signed_unsigned_comparator #(
  parameter int WIDTH = 5
) (
  input  logic [WIDTH-1:0] i_A,
  input  logic [WIDTH-1:0] i_B,
  input  logic            i_enable,
  input  logic            i_mode, // 1 = signed mode, 0 = magnitude mode
  output logic            o_greater,
  output logic            o_less,
  output logic            o_equal
);

  // Signed views of the inputs
  logic signed [WIDTH-1:0] sA;
  logic signed [WIDTH-1:0] sB;
  assign sA = i_A;
  assign sB = i_B;

  // Unsigned magnitude views: ignore MSB when WIDTH>1
  logic [WIDTH-1:0] uA;
  logic [WIDTH-1:0] uB;

  generate
    if (WIDTH > 1) begin : gen_width_gt1
      // Build unsigned magnitudes by zeroing the MSB
      assign uA = {1'b0, i_A[WIDTH-2:0]};
      assign uB = {1'b0, i_B[WIDTH-2:0]};
    end else begin : gen_width_eq1
      // WIDTH == 1: treat single-bit values directly
      assign uA = i_A;
      assign uB = i_B;
    end
  endgenerate

  // Pure combinational comparison
  always_comb begin
    o_greater = 1'b0;
    o_less    = 1'b0;
    o_equal   = 1'b0;

    if (i_enable) begin
      if (i_mode) begin
        // Signed comparison
        if ($signed(sA) > $signed(sB)) begin
          o_greater = 1'b1;
        end else if ($signed(sA) < $signed(sB)) begin
          o_less = 1'b1;
        end else begin
          o_equal = 1'b1;
        end
      end else begin
        // Magnitude (unsigned) comparison
        if (uA > uB) begin
          o_greater = 1'b1;
        end else if (uA < uB) begin
          o_less = 1'b1;
        end else begin
          o_equal = 1'b1;
        end
      end
    end
  end

endmodule
