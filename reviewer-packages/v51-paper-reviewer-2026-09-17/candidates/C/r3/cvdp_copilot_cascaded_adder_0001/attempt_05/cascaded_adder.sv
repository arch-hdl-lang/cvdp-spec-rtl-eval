module cascaded_adder #(
  parameter int IN_DATA_WIDTH = 16,
  parameter int IN_DATA_NS = 4,
  localparam int OUT_W = IN_DATA_WIDTH + $clog2(IN_DATA_NS),
  localparam int ACC_W = OUT_W + 1
) (
  input logic clk,
  input logic rst_n,
  input logic i_valid,
  input logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] i_data,
  output logic o_valid,
  output logic [OUT_W-1:0] o_data
);

  // Registered outputs: 1-cycle output registers. Total latency = 2 cycles
  // (1 cycle to register inputs, 1 cycle to register the computed sum).
  // Internal registers
  logic [IN_DATA_WIDTH * IN_DATA_NS-1:0] in_reg;
  logic valid_r1;
  logic [OUT_W-1:0] sum_r;
  // Combinational cascaded adder that operates on the registered input.
  logic [ACC_W-1:0] acc_w;
  logic [OUT_W-1:0] sum_comb;
  // temporary narrow element and widened temporary used inside the loop
  logic [IN_DATA_WIDTH-1:0] elt_bits;
  logic [ACC_W-1:0] elt_w;
  // Combinational accumulation over input slices using shift+trunc extraction
  // instead of variable part-selects. This avoids emitting variable part-
  // selects inside always/comb processes which some toolchains reject.
  always_comb begin
    acc_w = 0;
    for (int i = 0; i <= IN_DATA_NS - 1; i++) begin
      // extract element by shifting and truncating (safe for runtime i)
      elt_bits = IN_DATA_WIDTH'(in_reg >> i * IN_DATA_WIDTH);
      elt_w = ACC_W'($unsigned(elt_bits));
      acc_w = ($bits(acc_w) > $bits(elt_w) ? $bits(acc_w) : $bits(elt_w))'(acc_w + elt_w);
    end
    // final accumulator fits into OUT_W by design; take low bits
    sum_comb = acc_w[OUT_W - 1:0];
  end
  // Sequential logic: capture input when i_valid, register the combinational
  // sum into sum_r, and drive the 1-cycle output pipe registers. This yields
  // a two-cycle latency from i_data/i_valid to o_data/o_valid.
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      in_reg <= 0;
      o_data <= 0;
      o_valid <= 0;
      sum_r <= 0;
      valid_r1 <= 0;
    end else begin
      // sample incoming data when valid
      if (i_valid) begin
        in_reg <= i_data;
        valid_r1 <= 1'b1;
      end else begin
        valid_r1 <= 1'b0;
      end
      // compute-and-hold the sum of the registered input (combinational input)
      sum_r <= sum_comb;
      // drive the 1-cycle output registers (final output appears 1 cycle later)
      o_data <= sum_r;
      o_valid <= valid_r1;
    end
  end

endmodule

