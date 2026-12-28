module perfect_squares_generator #(
  localparam int N_W = 16
) (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [16:0] two_n;
  logic [16:0] delta_17;
  logic [32:0] next_ext;
  // ports
  // local parameter: base width (enough to hold 0..65535)
  // registers with asynchronous active-high reset; initialize to 1
  logic [N_W-1:0] n_r;
  logic [31:0] sqr_r;
  // combinational helpers
  // delta = 2*n + 1  (fits in 17 bits for n up to 65535)
  // compute 2*n in 17 bits (wrapping add keeps width 17), then add 1
  assign two_n = 17'(17'(n_r) + 17'(n_r));
  assign delta_17 = 17'(two_n + 17'd1);
  // compute next square with one extra bit to detect overflow; use wrapping add to keep 33 bits
  assign next_ext = 33'(33'(sqr_r) + 33'(delta_17));
  // output reflects the registered square
  assign sqr_o = sqr_r;
  // default clock domain
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      n_r <= 1;
      sqr_r <= 1;
    end else begin
      if (reset) begin
        // asynchronous reset value: prepare to emit first square (1)
        n_r <= 1;
        sqr_r <= 1;
      end else if (sqr_r == 32'd4294967295) begin
        // hold saturated maximum once reached
        sqr_r <= 32'd4294967295;
        // keep n_r stable when saturated
        n_r <= n_r;
      end else if (next_ext >= 33'd4294967296) begin
        // if next value would overflow 32 bits, saturate
        // saturate at 32'hFFFFFFFF on overflow
        sqr_r <= 32'd4294967295;
        // do not advance n_r further once saturated
        n_r <= n_r;
      end else begin
        // update square and advance base
        sqr_r <= 32'(next_ext);
        n_r <= (N_W > 1 ? N_W : 1)'(n_r + 1);
      end
    end
  end

endmodule

