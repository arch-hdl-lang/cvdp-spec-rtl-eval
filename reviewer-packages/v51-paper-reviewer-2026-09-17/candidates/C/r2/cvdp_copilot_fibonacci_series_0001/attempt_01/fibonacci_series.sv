module fibonacci_series (
  input logic clk,
  input logic rst,
  output logic [31:0] fib_out,
  output logic overflow_flag
);

  typedef enum logic [0:0] {
    RUNNING = 1'd0,
    OVERFLOWPULSE = 1'd1
  } fibonacci_series_state_t;
  
  fibonacci_series_state_t state_r, state_next;
  
  logic [31:0] reg_a;
  logic [31:0] reg_b;
  logic init_done;
  
  logic [32:0] next_fib;
  assign next_fib = reg_a + reg_b;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= RUNNING;
      reg_a <= 0;
      reg_b <= 1;
      init_done <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        RUNNING: begin
          // 32-bit Fibonacci sequence generator with overflow detection
          // Datapath registers: RegA = F(n-2), RegB = F(n-1)
          // Control flags
          // one-cycle post-reset hold for fib_out
          // Extended sum to detect 33rd bit overflow
          // conservative defaults; states override as needed
          // While waiting past reset, hold fib_out at 0; otherwise expose current RegB
          // mark that we've left the reset-hold after the first active cycle
          if (!init_done) begin
            init_done <= 1'b1;
          end
          // Compute next Fibonacci unless overflow would occur. On overflow, do not advance
          if (!next_fib[32]) begin
            reg_a <= reg_b;
            reg_b <= next_fib[31:0];
          end
        end
        OVERFLOWPULSE: begin
          // transition to pulse state when overflow is detected combinationally
          // during the pulse, present the final Fibonacci (RegB) and assert the flag
          // On the overflow cycle, assert the visible flag and restart the sequence
          init_done <= 1'b0;
          // ensure output holds 0 until first post-restart cycle
          reg_a <= 0;
          reg_b <= 1;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      RUNNING: begin
        if (next_fib[32]) state_next = OVERFLOWPULSE;
      end
      OVERFLOWPULSE: begin
        state_next = RUNNING;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    fib_out = 0;
    overflow_flag = 1'b0;
    unique case (state_r)
      RUNNING: begin
        if (!init_done) begin
          fib_out = 0;
        end else begin
          fib_out = reg_b;
        end
        overflow_flag = 1'b0;
      end
      OVERFLOWPULSE: begin
        fib_out = reg_b;
        overflow_flag = 1'b1;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_Running: cover property (@(posedge clk) state_r == RUNNING);
  _auto_reach_OverflowPulse: cover property (@(posedge clk) state_r == OVERFLOWPULSE);
  _auto_tr_RUNNING_to_OVERFLOWPULSE: cover property (@(posedge clk) state_r == RUNNING && state_next == OVERFLOWPULSE);
  _auto_tr_OVERFLOWPULSE_to_RUNNING: cover property (@(posedge clk) state_r == OVERFLOWPULSE && state_next == RUNNING);
  // synopsys translate_on

endmodule

