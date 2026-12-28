// QAM16 demapper with interpolated-value error detection
module qam16_demapper_interpolated #(
  parameter int N = 4,
  parameter int OUT_WIDTH = 4,
  parameter int IN_WIDTH = 3,
  parameter int ERROR_THRESHOLD = 1,
  localparam int TOT_ITEMS = N + N / 2
) (
  input logic signed [TOT_ITEMS-1:0] [IN_WIDTH-1:0] I,
  input logic signed [TOT_ITEMS-1:0] [IN_WIDTH-1:0] Q,
  output logic [N * OUT_WIDTH-1:0] bits,
  output logic error_flag
);

  function automatic logic [1:0] map_level_to_bits(input logic signed [IN_WIDTH-1:0] v);
    if (v == -3) begin
      map_level_to_bits = 2'd0;
    end else if (v == -1) begin
      map_level_to_bits = 2'd1;
    end else begin
      if (v == 1) begin
        map_level_to_bits = 2'd2;
      end else if (v == 3) begin
        map_level_to_bits = 2'd3;
      end else begin
        map_level_to_bits = 2'd0;
      end
    end
  endfunction
  
  // fixed at 4 by contract
  // fixed at 3 by contract
  // allowed deviation threshold
  // total packed items: N mapped symbols + N/2 interpolated samples
  // inputs: packed vector of signed IN_WIDTH lanes
  // outputs
  // internal wires
  logic [N * OUT_WIDTH-1:0] out_bits;
  logic any_err;
  // helper: map a signed IN_WIDTH level to 2 bits
  always_comb begin
    out_bits = 0;
    any_err = 1'b0;
    for (int blk = 0; blk <= N / 2 - 1; blk++) begin
      // compute absolute difference for I (simpler expressions to avoid hoisted temps)
      if ($signed($signed(I[blk * 3 + 1])) - ($signed($signed(I[blk * 3])) + $signed($signed(I[blk * 3 + 2])) >>> 1) < 0) begin
        if ((IN_WIDTH + 1)'($unsigned(-($signed($signed(I[blk * 3 + 1])) - ($signed($signed(I[blk * 3])) + $signed($signed(I[blk * 3 + 2])) >>> 1)))) > (IN_WIDTH + 1)'(ERROR_THRESHOLD)) begin
          any_err = 1'b1;
        end
      end else if ((IN_WIDTH + 1)'($unsigned($signed($signed(I[blk * 3 + 1])) - ($signed($signed(I[blk * 3])) + $signed($signed(I[blk * 3 + 2])) >>> 1))) > (IN_WIDTH + 1)'(ERROR_THRESHOLD)) begin
        any_err = 1'b1;
      end
      // compute absolute difference for Q
      if ($signed($signed(Q[blk * 3 + 1])) - ($signed($signed(Q[blk * 3])) + $signed($signed(Q[blk * 3 + 2])) >>> 1) < 0) begin
        if ((IN_WIDTH + 1)'($unsigned(-($signed($signed(Q[blk * 3 + 1])) - ($signed($signed(Q[blk * 3])) + $signed($signed(Q[blk * 3 + 2])) >>> 1)))) > (IN_WIDTH + 1)'(ERROR_THRESHOLD)) begin
          any_err = 1'b1;
        end
      end else if ((IN_WIDTH + 1)'($unsigned($signed($signed(Q[blk * 3 + 1])) - ($signed($signed(Q[blk * 3])) + $signed($signed(Q[blk * 3 + 2])) >>> 1))) > (IN_WIDTH + 1)'(ERROR_THRESHOLD)) begin
        any_err = 1'b1;
      end
      // assemble two symbols and place into output word
      // place symbols in increasing index order (symbol 0 occupies the least-significant OUT_WIDTH bits)
      out_bits[blk * 2 * OUT_WIDTH +: OUT_WIDTH] = {map_level_to_bits($signed(I[blk * 3])), map_level_to_bits($signed(Q[blk * 3]))};
      out_bits[(blk * 2 + 1) * OUT_WIDTH +: OUT_WIDTH] = {map_level_to_bits($signed(I[blk * 3 + 2])), map_level_to_bits($signed(Q[blk * 3 + 2]))};
    end
    bits = out_bits;
    error_flag = any_err;
  end

endmodule

