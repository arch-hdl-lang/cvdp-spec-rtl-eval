//! ---
//! spec_md: doc/specs/data_width_converter.md
//! tags: [data_width_converter, aggregation, concat]
//! ---
//!
//! 32->128 data width converter: collects four consecutive 32-bit inputs
//! when data_valid is asserted and emits a 128-bit concatenation with
//! a one-cycle-valid pulse. Async active-high reset clears internal state.
/// Data-width converter: collects four 32-bit words and emits a 128-bit
/// concatenation once four valid inputs have been received.
module data_width_converter #(
  localparam int COUNT_W = 2
) (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  //! Aggregates four sequential 32-bit samples into a single 128-bit word.
  // local parameter for counter width (needs to hold 0..3)
  // internal storage for the four 32-bit lanes
  logic [COUNT_W-1:0] cnt;
  logic [31:0] lane0;
  logic [31:0] lane1;
  logic [31:0] lane2;
  // default sequential clock
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      cnt <= 0;
      lane0 <= 0;
      lane1 <= 0;
      lane2 <= 0;
    end else begin
      // default next: clear the output-valid unless explicitly set below
      if (data_valid) begin
        if (cnt == 0) begin
          lane0 <= data_in;
          cnt <= (COUNT_W > 1 ? COUNT_W : 1)'(cnt + 1);
        end else if (cnt == 1) begin
          lane1 <= data_in;
          cnt <= (COUNT_W > 1 ? COUNT_W : 1)'(cnt + 1);
        end else if (cnt == 2) begin
          lane2 <= data_in;
          cnt <= (COUNT_W > 1 ? COUNT_W : 1)'(cnt + 1);
        end else if (cnt == 3) begin
          // assemble: first-received in MSB chunk, last-received in LSB chunk
          // o_data_out and its valid are produced one cycle later (@1)
          // prepare for next packet
          cnt <= 0;
          lane0 <= 0;
          lane1 <= 0;
          lane2 <= 0;
        end
      end
    end
  end
  always_ff @(posedge clk) begin
    o_data_out_valid <= 1'b0;
    if (data_valid) begin
      if (cnt == 0) begin
      end else if (cnt == 1) begin
      end else if (cnt == 2) begin
      end else if (cnt == 3) begin
        o_data_out <= {lane0, lane1, lane2, data_in};
        o_data_out_valid <= 1'b1;
      end
    end
  end

endmodule

