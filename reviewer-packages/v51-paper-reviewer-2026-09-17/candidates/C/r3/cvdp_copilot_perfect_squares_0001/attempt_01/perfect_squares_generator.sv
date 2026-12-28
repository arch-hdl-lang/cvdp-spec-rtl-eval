/// perfect_squares_generator.arch
/// Generates sequential perfect squares starting at 1 using the
/// odd-number incremental method: next_square = current + (2*n + 1).
/// Asynchronous active-high reset initializes to first square (1).
module perfect_squares_generator #(
  localparam int N_W = 16,
  localparam int MAX32 = 4294967295
) (
  input logic clk,
  input logic reset,
  output logic [31:0] sqr_o
);

  logic [16:0] n_ext;
  logic [16:0] delta;
  logic [31:0] delta32;
  logic [31:0] sum32_wrapped;
  logic will_overflow;
  // Width for the base integer `n`. sqrt(0xFFFFFFFF) < 65536 → 16 bits sufficient.
  // Stored state: current square and current base n (starts at 1).
  logic [31:0] sqr_r;
  logic [N_W-1:0] n_r;
  // Expose the registered square as the output (combinational view of state).
  assign sqr_o = sqr_r;
  // Wide combinational intermediates used by the sequential update.
  // `let` must be declared at module scope; their values follow the
  // current register contents and are sampled in the `seq` block.
  // Compute the odd increment as a small-width value and use a safe
  // subtraction-based overflow check so the addition does not require
  // aggressive auto-widening of intermediates.
  assign n_ext = 17'($unsigned(n_r));
  assign delta = ((17 > 2 ? 17 : 2) > 1 ? (17 > 2 ? 17 : 2) : 1)'((17 > 2 ? 17 : 2)'(n_ext * 2) + 1);
  // 2*n + 1, fits in 17 bits
  assign delta32 = 32'($unsigned(delta));
  // Use wrapping add at 32 bits to detect unsigned overflow: if (a +% b) < a
  // then the true sum exceeded 32 bits. When no overflow, sum32_wrapped is exact.
  assign sum32_wrapped = 32'(sqr_r + delta32);
  assign will_overflow = sum32_wrapped < sqr_r;
  // Sequential update on the rising edge of clk.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      n_r <= 1;
      sqr_r <= 1;
    end else begin
      // Asynchronous reset handled by register declarations (reset reset => ...)
      if (sqr_r == MAX32) begin
        // already saturated — remain at max
        sqr_r <= MAX32;
        n_r <= n_r;
      end else if (will_overflow) begin
        // hold n
        // overflow beyond 32 bits
        sqr_r <= MAX32;
        // saturate to max
        n_r <= n_r;
      end else begin
        // stop incrementing once saturated
        sqr_r <= sum32_wrapped;
        n_r <= (N_W > 1 ? N_W : 1)'(n_r + 1);
      end
      // increment base for next square
    end
  end

endmodule

