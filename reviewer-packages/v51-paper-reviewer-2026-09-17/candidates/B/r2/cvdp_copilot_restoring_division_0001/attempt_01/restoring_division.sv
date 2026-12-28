// restoring_division.sv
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
    valid <= 1'b0; // default: valid asserted for one cycle when done

    if (!busy) begin
      // Idle: accept start to begin a division
      if (start) begin
        // Latch inputs and initialize
        dividend_reg <= dividend;
        divisor_reg  <= divisor;
        rem_reg      <= '0;
        quot_reg     <= '0;
        iter         <= 0;
        busy         <= 1'b1;
      end
    end else begin
      // Busy: perform iterations
      if (iter < WIDTH) begin
        // bring in next MSB of dividend
        logic next_bit;
        logic [WIDTH-1:0] rem_shift;
        logic [WIDTH:0] trial_local;

        next_bit = dividend_reg[WIDTH-1-iter];
        rem_shift = {rem_reg[WIDTH-2:0], next_bit};
        // trial subtract: extend to WIDTH+1 bits to detect negative
        trial_local = {1'b0, rem_shift} - {1'b0, divisor_reg};
        if (trial_local[WIDTH] == 1'b0) begin
          // non-negative: accept subtraction
          rem_reg  <= trial_local[WIDTH-1:0];
          quot_reg <= {quot_reg[WIDTH-2:0], 1'b1};
        end else begin
          // negative: restore remainder, set quotient bit to 0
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

      // If we've reached TOTAL_OPS, finish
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
