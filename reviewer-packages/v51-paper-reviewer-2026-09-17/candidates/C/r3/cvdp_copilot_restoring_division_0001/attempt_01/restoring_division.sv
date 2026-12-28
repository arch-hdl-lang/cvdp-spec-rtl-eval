/// Restoring division FSM: iterative restoring division for unsigned operands.
/// Processes one dividend/divisor pair on `start`; emits `quotient`, `remainder`,
/// and a one-cycle `valid` pulse when done. Async active-low reset `rst`.
module restoring_division #(
  parameter int WIDTH = 6,
  localparam int COUNT_W = $clog2(WIDTH + 2),
  localparam [COUNT_W-1:0] CYCLES = COUNT_W'(WIDTH + ((WIDTH & WIDTH - 1) == 0 ? 0 : 1))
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

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    RUN = 2'd1,
    DONE = 2'd2
  } restoring_division_state_t;
  
  restoring_division_state_t state_r, state_next;
  
  logic [WIDTH-1:0] divisor_r;
  logic [WIDTH-1:0] shift_div_r;
  logic [WIDTH-1:0] rem_r;
  logic [WIDTH-1:0] quotient_r;
  logic [COUNT_W-1:0] count_r;
  
  logic [0:0] msb;
  assign msb = shift_div_r[WIDTH - 1];
  logic [WIDTH + 1-1:0] rem_shifted;
  assign rem_shifted = rem_r << 1 | (WIDTH + 1)'($unsigned(msb));
  logic [WIDTH + 1-1:0] div_ext;
  assign div_ext = (WIDTH + 1)'($unsigned(divisor_r));
  logic [WIDTH + 1-1:0] trial;
  assign trial = ($bits(rem_shifted) > $bits(div_ext) ? $bits(rem_shifted) : $bits(div_ext))'(rem_shifted - div_ext);
  logic qbit;
  assign qbit = trial[WIDTH] == 0;
  logic [WIDTH-1:0] rem_if_pos;
  assign rem_if_pos = trial[WIDTH - 1:0];
  logic [WIDTH-1:0] rem_if_neg;
  assign rem_if_neg = rem_shifted[WIDTH - 1:0];
  logic [WIDTH-1:0] qshifted;
  assign qshifted = WIDTH > 1 ? {quotient_r[WIDTH - 2:0], qbit} : WIDTH'($unsigned(qbit));
  
  always_ff @(posedge clk or negedge rst) begin
    if ((!rst)) begin
      state_r <= IDLE;
      divisor_r <= 0;
      shift_div_r <= 0;
      rem_r <= 0;
      quotient_r <= 0;
      count_r <= 0;
      quotient <= 0;
      remainder <= 0;
      valid <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Registered outputs presented with a single-cycle-valid pulse.
          // cycles: WIDTH if power-of-two, else WIDTH+1 (per spec)
          // CYCLES typed to the counter width to avoid Verilator width-expand warnings
          // Datapath registers
          // shifting window of dividend bits
          // WIDTH-bit remainder state
          // remaining-iteration counter
          // Combinational intermediates (recomputed each cycle from current regs)
          // extend the single-bit msb to match the shifted remainder width to avoid
          // warnings about operand width expansion
          // wrapping sub, width preserved
          // next-quotient bit concatenation (handles WIDTH==1 safely)
          // next-quotient concatenation (use qbit directly to avoid widen/trunc warnings)
          // no combinational top-level outputs; defaults kept for clarity
          // load inputs on start (sampled at rising edge) and begin RUN
          if (start) begin
            divisor_r <= divisor;
            shift_div_r <= dividend;
            rem_r <= 0;
            quotient_r <= 0;
            // write the typed CYCLES value into the sized counter
            count_r <= CYCLES;
          end
        end
        RUN: begin
          // perform one restoring-division iteration per clock while count_r > 0
          if (count_r != 0) begin
            // decide quotient bit and update remainder
            if (qbit) begin
              rem_r <= rem_if_pos;
            end else begin
              rem_r <= rem_if_neg;
            end
            // shift dividend window left by one (next MSB comes into position)
            shift_div_r <= shift_div_r << 1;
            // append quotient bit to running quotient (maintain WIDTH bits)
            // build next quotient without introducing an intermediate wider shift
            quotient_r <= qshifted;
            // decrement counter
            count_r <= count_r - 1;
          end
        end
        DONE: begin
          // When we see count_r == 1 at the cycle boundary, this RUN cycle is the last
          // iteration; request DONE as the next state so the last seq executes this cycle
          // present results for one cycle via 1-cycle registered outputs
          quotient <= quotient_r;
          remainder <= rem_r;
          valid <= 1'b1;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (start) state_next = RUN;
      end
      RUN: begin
        if (count_r == 1) state_next = DONE;
        else if (!(count_r == 1)) state_next = RUN;
      end
      DONE: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      IDLE: begin
      end
      RUN: begin
      end
      DONE: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: restoring_division.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_RUN: cover property (@(posedge clk) state_r == RUN);
  _auto_reach_DONE: cover property (@(posedge clk) state_r == DONE);
  _auto_tr_IDLE_to_RUN: cover property (@(posedge clk) state_r == IDLE && state_next == RUN);
  _auto_tr_RUN_to_DONE: cover property (@(posedge clk) state_r == RUN && state_next == DONE);
  _auto_tr_RUN_to_RUN: cover property (@(posedge clk) state_r == RUN && state_next == RUN);
  _auto_tr_DONE_to_IDLE: cover property (@(posedge clk) state_r == DONE && state_next == IDLE);
  // synopsys translate_on

endmodule

// return to IDLE unconditionally (outputs visible for one cycle)
