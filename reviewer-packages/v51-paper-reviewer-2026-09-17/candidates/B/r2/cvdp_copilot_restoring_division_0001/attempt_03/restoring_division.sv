// restoring_division.sv (repair attempt 3)
module restoring_division #(
  parameter int WIDTH = 6
)(
  input  logic                   clk,
  input  logic                   rst, // active-low asynchronous reset
  input  logic                   start,
  input  logic [WIDTH-1:0]       dividend,
  input  logic [WIDTH-1:0]       divisor,
  output logic [WIDTH-1:0]       quotient,
  output logic [WIDTH-1:0]       remainder,
  output logic                   valid
);

// Internal registers
logic [WIDTH-1:0] dividend_reg;
logic [WIDTH-1:0] divisor_reg;
logic [WIDTH-1:0] rem_reg;
logic [WIDTH-1:0] quot_reg;
int unsigned iter; // iteration counter
logic busy;

// combinational helpers to avoid blocking assignments in sequential block
logic [WIDTH-1:0] rem_shift_comb;
logic [WIDTH:0] trial_local_comb;

// Async active-low reset
always_ff @(posedge clk or negedge rst) begin
  if (!rst) begin
    dividend_reg <= '0;
    divisor_reg  <= '0;
    rem_reg      <= '0;
    quot_reg     <= '0;
    iter         <= 0;
    busy         <= 1'b0;
    valid        <= 1'b0;
  end else begin
    // default clear valid each cycle; will be set when finishing
    valid <= 1'b0;

    if (!busy) begin
      // Idle: accept start to begin a division
      if (start) begin
        // Latch inputs for subsequent iterations
        dividend_reg <= dividend;
        divisor_reg  <= divisor;
        // initialize remainder and quotient
        rem_reg  <= '0;
        quot_reg <= '0;

        iter <= 0;
        busy <= 1'b1;
      end
    end else begin
      // Busy: perform one iteration per clock. Process MSB first.
      if (iter < WIDTH) begin
        if (trial_local_comb[WIDTH] == 1'b0) begin
          rem_reg  <= trial_local_comb[WIDTH-1:0];
          quot_reg <= (quot_reg << 1) | {{(WIDTH-1){1'b0}}, 1'b1};
        end else begin
          rem_reg  <= rem_shift_comb;
          quot_reg <= (quot_reg << 1) | {{(WIDTH-1){1'b0}}, 1'b0};
        end

        // If this was the last bit, finish and assert valid for one cycle
        if (iter == WIDTH-1) begin
          busy <= 1'b0;
          valid <= 1'b1;
        end

        iter <= iter + 1;
      end
    end
  end
end

// Drive outputs
assign quotient  = quot_reg;
assign remainder = rem_reg;
// Combinational logic block: compute candidate shifted remainder and trial
// subtraction so sequential block can use non-blocking assigns only.
always_comb begin
  // select next dividend bit safely (avoid indexing when iter >= WIDTH)
  rem_shift_comb = (rem_reg << 1) |
                   {{(WIDTH-1){1'b0}}, dividend_reg[(iter < WIDTH) ? (WIDTH-1-iter) : 0]};
  trial_local_comb = {1'b0, rem_shift_comb} - {1'b0, divisor_reg};
end

endmodule
