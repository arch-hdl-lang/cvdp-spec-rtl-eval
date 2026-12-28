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
  // Registered outputs: drive the external ports from small registered
  // signals. This avoids simulator mismatches with direct always_comb
  // assignments to ports while preserving the required one-cycle valid
  // pulse when the fourth word is accepted. The output is sampled from
  // pre-update state at the same rising edge that sees the fourth valid
  // input.
  logic [127:0] o_data_out_r;
  logic o_data_out_valid_r;
  assign o_data_out = o_data_out_r;
  assign o_data_out_valid = o_data_out_valid_r;
  // expose the registered signals on the ports
  // Sequential capture: on each rising clock with data_valid, latch the input
  // into the next chunk. When the fourth word arrives (count_r == 3) we
  // clear state to prepare for the next aggregation.
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      chunk0 <= 0;
      chunk1 <= 0;
      chunk2 <= 0;
      count_r <= 0;
      o_data_out_r <= 0;
      o_data_out_valid_r <= 0;
    end else begin
      if (reset) begin
        // asynchronous reset handled by reg default above; also clear outputs
        chunk0 <= 0;
        chunk1 <= 0;
        chunk2 <= 0;
        count_r <= 0;
        o_data_out_r <= 0;
        o_data_out_valid_r <= 1'b0;
      end else begin
        // default: no valid output unless the fourth word is accepted this
        // cycle. Clear the registered valid each cycle unless set below.
        o_data_out_valid_r <= 1'b0;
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
            // Completed a 4-word group this cycle; capture concatenated output
            // from pre-update chunks plus the current data_in, and clear state
            // for the next group.
            o_data_out_r <= {chunk0, chunk1, chunk2, data_in};
            o_data_out_valid_r <= 1'b1;
            chunk0 <= 0;
            chunk1 <= 0;
            chunk2 <= 0;
            count_r <= 0;
          end
        end
      end
    end
  end

endmodule

