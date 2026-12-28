module data_width_converter (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  // Parameters: none
  // Ports
  // Registers default: asynchronous active-high reset (port `reset`)
  // Internal storage for the four 32-bit words (we keep three stored; the
  // fourth is the current cycle's data_in so output can be generated in the
  // same cycle the fourth valid word arrives).
  logic [2:0] count_r;
  // counts previously stored words (0..3)
  logic [31:0] chunk0;
  logic [31:0] chunk1;
  logic [31:0] chunk2;
  // Combinational output: produce the 128-bit concatenation in the same
  // cycle the fourth valid input is presented. If not complete, outputs are
  // inactive (zero / false).
  always_comb begin
    o_data_out = 0;
    o_data_out_valid = 1'b0;
    if (data_valid && count_r == 3) begin
      // order: first-received occupies MSB (127:96), then next (95:64), then
      // next (63:32), and the current data_in fills LSB (31:0).
      o_data_out = {chunk0, chunk1, chunk2, data_in};
      o_data_out_valid = 1'b1;
    end
  end
  // Sequential capture: on each rising clock with data_valid, latch the input
  // into the next chunk. When the fourth word arrives (count_r == 3) we
  // clear state to prepare for the next aggregation.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      chunk0 <= 0;
      chunk1 <= 0;
      chunk2 <= 0;
      count_r <= 0;
    end else begin
      if (data_valid) begin
        if (count_r == 0) begin
          chunk0 <= data_in;
          count_r <= 1;
        end else if (count_r == 1) begin
          chunk1 <= data_in;
          count_r <= 2;
        end else if (count_r == 2) begin
          chunk2 <= data_in;
          count_r <= 3;
        end else if (count_r == 3) begin
          // Completed a 4-word group this cycle; clear buffers and count so the
          // next valid input starts a new aggregation.
          chunk0 <= 0;
          chunk1 <= 0;
          chunk2 <= 0;
          count_r <= 0;
        end
      end
    end
  end

endmodule

