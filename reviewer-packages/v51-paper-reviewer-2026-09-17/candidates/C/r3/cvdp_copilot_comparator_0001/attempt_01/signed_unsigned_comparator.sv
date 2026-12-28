// Signed / Magnitude comparator
// Parameterized WIDTH (default 5). When i_mode is high, compare as signed
// integers (MSB is sign). When i_mode is low, compare magnitudes (ignore MSB)
// All outputs are combinational and gated by i_enable.
module signed_unsigned_comparator #(
  parameter int WIDTH = 5,
  localparam int MAG_W = WIDTH - 1
) (
  input logic [WIDTH-1:0] i_A,
  input logic [WIDTH-1:0] i_B,
  input logic i_enable,
  input logic i_mode,
  output logic o_greater,
  output logic o_less,
  output logic o_equal
);

  logic s_gt;
  logic s_lt;
  logic s_eq;
  logic [MAG_W-1:0] mA;
  logic [MAG_W-1:0] mB;
  logic m_gt;
  logic m_lt;
  logic m_eq;
  // 1 = signed mode, 0 = magnitude mode
  // Intermediate expressions (module-scope lets)
  assign s_gt = $signed(i_A) > $signed(i_B);
  assign s_lt = $signed(i_A) < $signed(i_B);
  assign s_eq = $signed(i_A) == $signed(i_B);
  assign mA = i_A[WIDTH - 2:0];
  assign mB = i_B[WIDTH - 2:0];
  assign m_gt = mA > mB;
  assign m_lt = mA < mB;
  assign m_eq = mA == mB;
  always_comb begin
    if (!i_enable) begin
      o_greater = 1'b0;
      o_less = 1'b0;
      o_equal = 1'b0;
    end else if (i_mode) begin
      o_greater = s_gt;
      o_less = s_lt;
      o_equal = s_eq;
    end else begin
      o_greater = m_gt;
      o_less = m_lt;
      o_equal = m_eq;
    end
  end

endmodule

