// restoring_division.sv (repair attempt 2)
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

// Extra final cycle when WIDTH is not power of two
localparam bit IS_POW2 = ((WIDTH & (WIDTH-1)) == 0);
localparam int EXTRA_CYC = IS_POW2 ? 0 : 1;
localparam int TOTAL_OPS = WIDTH + EXTRA_CYC;

// Internal registers
logic [WIDTH-1:0] dividend_reg;
logic [WIDTH-1:0] divisor_reg;
logic [WIDTH-1:0] rem_reg;
logic [WIDTH-1:0] quot_reg;
int unsigned iter; // iteration counter
logic busy;

// temporaries used in sequential block
logic next_bit;
logic [WIDTH-1:0] rem_shift;
logic [WIDTH:0] trial_local;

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

        // Perform first iteration immediately in the start cycle so total
        // operation time matches spec (WIDTH cycles for pow2, WIDTH+1
        // otherwise). Use inputs directly for the first bit.
        next_bit <= dividend[WIDTH-1];
        rem_shift <= {rem_reg[WIDTH-2:0], next_bit}; // rem_reg is 0 here
        trial_local <= {1'b0, rem_shift} - {1'b0, divisor};
        if (trial_local[WIDTH] == 1'b0) begin
          rem_reg  <= trial_local[WIDTH-1:0];
          quot_reg <= {quot_reg[WIDTH-2:0], 1'b1};
        end else begin
          rem_reg  <= rem_shift;
          quot_reg <= {quot_reg[WIDTH-2:0], 1'b0};
        end

        iter <= 1;
        busy <= 1'b1;
      end
    end else begin
      // Busy: perform iterations (remaining ones)
      if (iter < WIDTH) begin
        next_bit <= dividend_reg[WIDTH-1-iter];
        rem_shift <= {rem_reg[WIDTH-2:0], next_bit};
        trial_local <= {1'b0, rem_shift} - {1'b0, divisor_reg};
        if (trial_local[WIDTH] == 1'b0) begin
          rem_reg  <= trial_local[WIDTH-1:0];
          quot_reg <= {quot_reg[WIDTH-2:0], 1'b1};
        end else begin
          rem_reg  <= rem_shift;
          quot_reg <= {quot_reg[WIDTH-2:0], 1'b0};
        end
        iter <= iter + 1;
      end else begin
        // iter >= WIDTH: optional extra cycle or finish
        if (EXTRA_CYC == 1 && iter < TOTAL_OPS) begin
          iter <= iter + 1; // consume extra cycle
        end else begin
          // finish
          busy <= 1'b0;
          valid <= 1'b1;
        end
      end

      // If we've reached TOTAL_OPS, finish (using old iter value)
      if (iter >= TOTAL_OPS) begin
        busy <= 1'b0;
        valid <= 1'b1;
      end
    end
  end
end

// Drive outputs
assign quotient  = quot_reg;
assign remainder = rem_reg;

endmodule
