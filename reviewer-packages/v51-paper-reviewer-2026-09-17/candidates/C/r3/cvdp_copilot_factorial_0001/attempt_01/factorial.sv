// Factorial implementation using a manual state register inside a module
module factorial (
  input logic clk,
  input logic arst_n,
  input logic [4:0] num_in,
  input logic start,
  output logic busy,
  output logic [63:0] fact,
  output logic done
);

  // state encoding: 0=IDLE, 1=BUSY, 2=DONE
  logic [1:0] state_r;
  logic [4:0] count_r;
  logic [63:0] result_r;
  assign busy = state_r == 1;
  always_ff @(posedge clk or negedge arst_n) begin
    if ((!arst_n)) begin
      count_r <= 0;
      done <= 0;
      fact <= 0;
      result_r <= 1;
      state_r <= 0;
    end else begin
      // idle
      if (state_r == 0) begin
        if (start) begin
          if (num_in == 0) begin
            fact <= 1;
            done <= 1'b1;
            state_r <= 2;
          end else begin
            count_r <= num_in;
            result_r <= 1;
            state_r <= 1;
          end
        end
      end else if (state_r == 1) begin
        // busy: perform one multiply per cycle
        if (count_r != 0) begin
          result_r <= 64'(result_r * 64'(count_r));
          count_r <= (5 > 1 ? 5 : 1)'(count_r - 1);
          if (count_r == 1) begin
            fact <= 64'(result_r * 64'(count_r));
            done <= 1'b1;
            state_r <= 2;
          end
        end
      end else if (state_r == 2) begin
        // done: one-cycle pulse then go to idle
        state_r <= 0;
      end
    end
  end

endmodule

