module perfect_squares_generator (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [31:0] n32;
  logic [31:0] inc32;
  logic [33:0] sum34;
  logic [33:0] max32_34;
  // Ports: clock, asynchronous active-high reset, 32-bit square output
  // Internal state: base n and current square. Start at n=1, square=1 after reset.
  logic [15:0] n_r;
  // base integer (1..65535)
  logic [31:0] sqr_r;
  // current square value
  // Combinational helpers: widen n and compute increment and a 33-bit sum to detect overflow
  assign n32 = 32'(n_r);
  assign inc32 = ((32 > 2 ? 32 : 2) > 1 ? (32 > 2 ? 32 : 2) : 1)'((32 > 2 ? 32 : 2)'(n32 * 2) + 1);
  // add in a wider 34-bit space to detect overflow cleanly (auto-widen of add yields +1)
  // compute the add in a 34-bit space: resize operands to 33 bits so the sum is 34 bits
  assign sum34 = 33'(sqr_r) + 33'(inc32);
  assign max32_34 = 34'(32'd4294967295);
  // Default clock domain for sequential blocks
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      n_r <= 1;
      sqr_r <= 1;
    end else begin
      // Saturation guard: if already saturated, hold; if next exceeds 32-bit max, saturate
      if (sqr_r == 32'd4294967295) begin
        sqr_r <= sqr_r;
        n_r <= n_r;
      end else if (sum34 > max32_34) begin
        sqr_r <= 32'd4294967295;
        // when saturating the square, stop incrementing n to avoid further wrap attempts
        n_r <= n_r;
      end else begin
        // normal next square and increment n (but cap n at 65535 to avoid overflow on next step)
        sqr_r <= 32'(sum34);
        if (n_r == 16'd65535) begin
          n_r <= n_r;
        end else begin
          n_r <= (16 > 1 ? 16 : 1)'(n_r + 1);
        end
      end
    end
  end
  // Output reflects the registered square immediately (visible after posedge updates)
  assign sqr_o = sqr_r;

endmodule

