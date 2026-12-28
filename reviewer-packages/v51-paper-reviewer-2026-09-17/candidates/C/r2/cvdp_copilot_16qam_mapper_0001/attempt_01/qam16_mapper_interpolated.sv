module qam16_mapper_interpolated #(
  parameter int N = 4,
  parameter int IN_WIDTH = 4,
  parameter int OUT_WIDTH = 3
) (
  input logic [N * IN_WIDTH-1:0] bits,
  output logic [(N + N / 2) * OUT_WIDTH-1:0] I,
  output logic [(N + N / 2) * OUT_WIDTH-1:0] Q
);

  // Packed input: N symbols of IN_WIDTH bits each
  // Packed outputs: (N + N/2) entries of OUT_WIDTH each
  // Internal per-symbol mapped components (signed)
  logic signed [N-1:0] [OUT_WIDTH-1:0] i_sym;
  logic signed [N-1:0] [OUT_WIDTH-1:0] q_sym;
  // per-symbol raw extracted input groups
  logic [N-1:0] [IN_WIDTH-1:0] sym_grp;
  // Intermediate interpolated sums (one bit wider)
  logic signed [N / 2-1:0] [OUT_WIDTH + 1-1:0] i_interp_wide;
  logic signed [N / 2-1:0] [OUT_WIDTH + 1-1:0] q_interp_wide;
  always_comb begin
    // Map each 4-bit input symbol into I/Q signed values {-3,-1,1,3}
    for (int i = 0; i <= N - 1; i++) begin
      // extract the raw 4-bit group for symbol i
      sym_grp[i] = bits[i * IN_WIDTH +: IN_WIDTH];
      // MSBs -> I component, LSBs -> Q component
      unique case (sym_grp[i][IN_WIDTH - 1 -: 2])
        0: begin
          i_sym[i] = -3;
        end
        1: begin
          i_sym[i] = -1;
        end
        2: begin
          i_sym[i] = 1;
        end
        3: begin
          i_sym[i] = 3;
        end
      endcase
      unique case (sym_grp[i][1 -: 2])
        0: begin
          q_sym[i] = -3;
        end
        1: begin
          q_sym[i] = -1;
        end
        2: begin
          q_sym[i] = 1;
        end
        3: begin
          q_sym[i] = 3;
        end
      endcase
    end
    // Compute interpolated sums (wide) and then narrow by dividing by 2
    for (int p = 0; p <= N / 2 - 1; p++) begin
      i_interp_wide[p] = $signed($signed(i_sym[2 * p])) + $signed($signed(i_sym[2 * p + 1]));
      q_interp_wide[p] = $signed($signed(q_sym[2 * p])) + $signed($signed(q_sym[2 * p + 1]));
    end
    // Pack outputs in order: symbol0, interp, symbol1 for each pair
    for (int p = 0; p <= N / 2 - 1; p++) begin
      // mapped first symbol
      I[p * 3 * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(i_sym[2 * p]));
      Q[p * 3 * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(q_sym[2 * p]));
      // interpolated value: (a + b) / 2  -> arithmetic right shift by 1
      I[(p * 3 + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(OUT_WIDTH'($signed(i_interp_wide[p]) >>> 1));
      Q[(p * 3 + 1) * OUT_WIDTH +: OUT_WIDTH] = $unsigned(OUT_WIDTH'($signed(q_interp_wide[p]) >>> 1));
      // mapped second symbol
      I[(p * 3 + 2) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(i_sym[2 * p + 1]));
      Q[(p * 3 + 2) * OUT_WIDTH +: OUT_WIDTH] = $unsigned($signed(q_sym[2 * p + 1]));
    end
  end

endmodule

