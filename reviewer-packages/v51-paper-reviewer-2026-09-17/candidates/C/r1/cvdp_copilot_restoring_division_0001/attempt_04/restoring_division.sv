module restoring_division #(
  parameter int WIDTH = 6,
  localparam int COUNT_W = $clog2(WIDTH + 1),
  localparam int IS_POW2 = 1 << $clog2(WIDTH) == WIDTH ? 1 : 0
) (
  input logic clk,
  input logic rst,
  input logic start,
  input logic [WIDTH-1:0] dividend,
  input logic [WIDTH-1:0] divisor,
  output logic [WIDTH-1:0] quotient,
  output logic [WIDTH-1:0] remainder,
  output logic valid
);

  logic [0:0] next_bit;
  logic [WIDTH + 1-1:0] next_bit_ext;
  logic [WIDTH + 1-1:0] rem_shift;
  logic [WIDTH + 1-1:0] divisor_ext;
  logic [WIDTH + 2-1:0] trial;
  logic [WIDTH-1:0] one_ext;
  // Ports
  // active-low asynchronous reset
  // local parameters
  // detect whether WIDTH is an exact power of two at compile time
  // IS_POW2 is 1 when WIDTH is an exact power-of-two, else 0.
  // Use a numeric 0/1 value to avoid width-expansion warnings in generated SV.
  // internal registers with async active-low reset
  logic [WIDTH-1:0] dividend_r;
  logic [WIDTH-1:0] divisor_r;
  logic [WIDTH-1:0] quotient_r;
  logic [WIDTH + 1-1:0] rem_r;
  logic [COUNT_W-1:0] count_r;
  logic busy;
  logic valid_r;
  logic extra_cycle;
  // combinational helpers (derived from registers)
  assign next_bit = dividend_r[count_r];
  // shifting can widen; explicitly truncate/resize to WIDTH+1
  // take the lower WIDTH+1 bits of the left-shifted remainder, then append next_bit
  // extend next_bit to match the remainder width before OR to avoid width-expansion warnings
  assign next_bit_ext = (WIDTH + 1)'(next_bit);
  logic [$bits(rem_r << 1)-1:0] arch_idx_base_0;
  assign arch_idx_base_0 = rem_r << 1;
  assign rem_shift = arch_idx_base_0[WIDTH:0] | next_bit_ext;
  assign divisor_ext = (WIDTH + 1)'(divisor_r);
  // subtraction may widen by one bit for borrow; keep that extra bit
  assign trial = rem_shift - divisor_ext;
  assign one_ext = WIDTH'(1);
  // expose outputs combinationally from internal registers
  assign quotient = quotient_r;
  assign remainder = rem_r[WIDTH - 1:0];
  assign valid = valid_r;
  // default clock for seq blocks
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      busy <= 1'b0;
      count_r <= 0;
      dividend_r <= 0;
      divisor_r <= 0;
      extra_cycle <= 1'b0;
      quotient_r <= 0;
      rem_r <= 0;
      valid_r <= 1'b0;
    end else begin
      // clear valid each cycle unless set below
      valid_r <= 1'b0;
      extra_cycle <= 1'b0;
      if (!busy) begin
        if (start) begin
          // latch inputs and initialize
          dividend_r <= dividend;
          divisor_r <= divisor;
          rem_r <= 0;
          quotient_r <= 0;
          count_r <= COUNT_W'(WIDTH - 1);
          busy <= 1'b1;
        end
      end else if (!extra_cycle) begin
        // if an extra finalization cycle was requested, skip performing
        // another shift/subtract iteration — the extra cycle only
        // finalizes (sets valid and clears busy). This avoids shifting
        // the dividend bit twice when WIDTH is not a power-of-two.
        // one restoring-division iteration (combinational helpers declared above)
        // if the top extra bit is 0 the subtraction did not borrow (non-negative)
        if (trial[WIDTH + 1] == 0) begin
          // take the low WIDTH+1 bits as the new remainder
          rem_r <= trial[WIDTH:0];
          // set quotient bit at position count_r
          quotient_r <= quotient_r | one_ext << count_r;
        end else begin
          rem_r <= rem_shift;
        end
        if (count_r == 0) begin
          // if WIDTH is power-of-two we can finish in WIDTH cycles
          if (IS_POW2 == 1) begin
            busy <= 1'b0;
            valid_r <= 1'b1;
          end else begin
            // require one extra cycle for non-power-of-two widths
            extra_cycle <= 1'b1;
          end
        end else begin
          count_r <= COUNT_W'(count_r - 1);
        end
      end
      // handle the extra finalization cycle for non-power-of-two WIDTH
      if (extra_cycle) begin
        busy <= 1'b0;
        valid_r <= 1'b1;
        extra_cycle <= 1'b0;
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_bitsel_0: assert property (@(posedge clk) disable iff (!rst) (((!(!busy)) && (!extra_cycle)) |-> (int'(WIDTH + 1) < (0))))
    else $fatal(1, "BOUNDS VIOLATION: restoring_division._auto_bound_bitsel_0");
  // synopsys translate_on

endmodule

