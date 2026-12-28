//! ---
//! spec_md: doc/specs/data_width_converter.md
//! tags: [data_width_converter, concat, streaming]
//! ---
//!
//! 32->128-bit data width converter.
//! Concatenates four sequential 32-bit samples into a single 128-bit word.
/// Data-width converter: collects four 32-bit words (data_in) sampled on
/// clk rising when data_valid is high and emits a 128-bit word with
/// o_data_out_valid asserted for the cycle the assembled word is presented.
module data_width_converter (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  logic [6:0] shift_amount;
  logic [127:0] insert;
  logic [127:0] new_buf;
  // Internal state: accumulation buffer, element counter, and output regs
  logic [127:0] s_buf;
  logic [1:0] count_r;
  // counts 0..3 received samples
  logic [127:0] out_r;
  logic out_valid_r;
  // Compute a safe, sized shift amount based on the 2-bit counter so
  // synthesis tools and linters see a fixed-width RHS for shifts.
  assign shift_amount = count_r == 0 ? 96 : count_r == 1 ? 64 : count_r == 2 ? 32 : 0;
  // Compose the shifted contribution of the incoming 32-bit sample.
  // Place the first sample received into bits [127:96], second into [95:64],
  // third into [63:32], fourth into [31:0] so final word is
  // {first, second, third, fourth}.
  assign insert = 128'($unsigned(data_in)) << shift_amount;
  assign new_buf = s_buf | insert;
  // Drive outputs from registered storage so outputs update after the
  // rising edge that accepted the fourth valid input.
  assign o_data_out = out_r;
  assign o_data_out_valid = out_valid_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      count_r <= 0;
      out_r <= 0;
      out_valid_r <= 1'b0;
      s_buf <= 0;
    end else begin
      // Normal operation: sample incoming words when data_valid is high.
      if (data_valid) begin
        // If this is the fourth sample (count_r == 3), produce output and
        // reset accumulation for the next group.
        if (count_r == 3) begin
          out_r <= new_buf;
          out_valid_r <= 1'b1;
          s_buf <= 0;
          count_r <= 0;
        end else begin
          s_buf <= new_buf;
          count_r <= (2 > 1 ? 2 : 1)'(count_r + 1);
          out_valid_r <= 1'b0;
        end
      end else begin
        // No new sample this cycle: hold accumulation and clear output-valid.
        out_valid_r <= 1'b0;
      end
    end
  end

endmodule

