// restoring_division.sv (repair attempt 4)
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

// Total cycles: WIDTH if WIDTH is power of two, otherwise WIDTH+1
localparam int TOTAL = ((WIDTH & (WIDTH-1)) == 0) ? WIDTH : (WIDTH + 1);

// Internal registers
logic [WIDTH-1:0] dividend_reg;
logic [WIDTH-1:0] divisor_reg;
logic [WIDTH-1:0] rem_reg;
logic [WIDTH-1:0] quot_reg;
int unsigned iter; // iteration counter
logic busy;

// combinational helpers
logic [WIDTH-1:0] rem_shift_comb;
logic [WIDTH:0]   trial_local_comb;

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
      // Busy: perform iterations. Only perform shift/sub during first WIDTH iterations.
      if (iter < WIDTH) begin
        // trial_local_comb is based on rem_shift_comb computed from current rem_reg
        if (trial_local_comb[WIDTH] == 1'b0) begin
          rem_reg  <= trial_local_comb[WIDTH-1:0];
          quot_reg <= (quot_reg << 1) | {{(WIDTH-1){1'b0}}, 1'b1};
        end else begin
          rem_reg  <= rem_shift_comb;
          quot_reg <= (quot_reg << 1) | {{(WIDTH-1){1'b0}}, 1'b0};
        end

        // If this was the last algorithm iteration and total cycles == WIDTH,
        // finish now. Otherwise (TOTAL == WIDTH+1) wait an extra cycle.
        if (iter == WIDTH-1) begin
          if (TOTAL == WIDTH) begin
            busy <= 1'b0;
            valid <= 1'b1;
          end
        end

        iter <= iter + 1;

      end else begin
        // extra cycle for non-power-of-two widths: when iter == WIDTH and TOTAL==WIDTH+1
        if ((iter == WIDTH) && (TOTAL == WIDTH+1)) begin
          busy <= 1'b0;
          valid <= 1'b1;
          iter <= iter + 1;
        end
      end
    end
  end
end

// Drive outputs
assign quotient  = quot_reg;
assign remainder = rem_reg;

// Combinational logic: compute shifted remainder and trial subtraction
always_comb begin
  // append next dividend bit when iter < WIDTH, else append 0
  rem_shift_comb = (rem_reg << 1) |
                   {{(WIDTH-1){1'b0}}, dividend_reg[(iter < WIDTH) ? (WIDTH-1-iter) : 0]};
  trial_local_comb = {1'b0, rem_shift_comb} - {1'b0, divisor_reg};
end

endmodule
