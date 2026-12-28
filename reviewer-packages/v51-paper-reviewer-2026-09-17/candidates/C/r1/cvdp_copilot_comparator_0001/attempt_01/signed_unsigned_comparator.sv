module signed_unsigned_comparator #(
  parameter int WIDTH = 5
) (
  input logic [WIDTH-1:0] i_A,
  input logic [WIDTH-1:0] i_B,
  input logic i_enable,
  input logic i_mode,
  output logic o_greater,
  output logic o_less,
  output logic o_equal
);

  logic [WIDTH-1:0] one_w;
  logic [WIDTH-1:0] mask;
  logic [WIDTH-1:0] mag_a;
  logic [WIDTH-1:0] mag_b;
  logic signed [WIDTH-1:0] sA;
  logic signed [WIDTH-1:0] sB;
  // 1 = signed mode, 0 = magnitude mode (ignore sign bit)
  // Magnitude (unsigned) view: ignore MSB (sign bit) and compare the remaining bits.
  // Build a mask with the lower WIDTH-1 bits set. For WIDTH==1 the mask becomes 0.
  // Build mask with lower WIDTH-1 bits set. Use typed arithmetic then resize to WIDTH
  assign one_w = WIDTH'(1);
  assign mask = WIDTH'((one_w << WIDTH - 1) - one_w);
  assign mag_a = i_A & mask;
  assign mag_b = i_B & mask;
  // Signed reinterpretation (two's complement) for signed-mode comparisons
  assign sA = $signed(i_A);
  assign sB = $signed(i_B);
  always_comb begin
    // Default inactive outputs when not enabled
    if (!i_enable) begin
      o_greater = 0;
      o_less = 0;
      o_equal = 0;
    end else if (i_mode) begin
      // signed mode
      if (sA > sB) begin
        o_greater = 1;
        o_less = 0;
        o_equal = 0;
      end else if (sA < sB) begin
        o_greater = 0;
        o_less = 1;
        o_equal = 0;
      end else begin
        o_greater = 0;
        o_less = 0;
        o_equal = 1;
      end
    end else if (mag_a > mag_b) begin
      // magnitude mode: compare unsigned magnitudes (lower bits only)
      o_greater = 1;
      o_less = 0;
      o_equal = 0;
    end else if (mag_a < mag_b) begin
      o_greater = 0;
      o_less = 1;
      o_equal = 0;
    end else begin
      o_greater = 0;
      o_less = 0;
      o_equal = 1;
    end
  end

endmodule

