module data_width_converter (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  // registers reset by the external asynchronous active-high `reset` signal
  // index of next write (0..3)
  logic [1:0] idx_r;
  // four 32-bit holding registers for the incoming words
  logic [31:0] buf0_r;
  logic [31:0] buf1_r;
  logic [31:0] buf2_r;
  // output register and valid flag
  logic [127:0] out_r;
  logic out_valid_r;
  // expose registered outputs as plain out ports (driven from regs)
  assign o_data_out = out_r;
  assign o_data_out_valid = out_valid_r;
  // clocked behavior: capture words on data_valid; emit a 128-bit word
  // when the fourth (idx == 3) valid word arrives. Output valid is pulsed
  // for one cycle. On reset all registers clear to zero.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      buf0_r <= 0;
      buf1_r <= 0;
      buf2_r <= 0;
      idx_r <= 0;
      out_r <= 0;
      out_valid_r <= 0;
    end else begin
      // default: deassert the valid flag unless a complete packet is produced
      out_valid_r <= 1'b0;
      if (data_valid) begin
        unique if (idx_r == 0) begin
          buf0_r <= data_in;
          idx_r <= 1;
        end else if (idx_r == 1) begin
          buf1_r <= data_in;
          idx_r <= 2;
        end else if (idx_r == 2) begin
          buf2_r <= data_in;
          idx_r <= 3;
        end else begin
          out_r <= {buf0_r, buf1_r, buf2_r, data_in};
          out_valid_r <= 1'b1;
          idx_r <= 0;
        end
      end
    end
  end

endmodule

