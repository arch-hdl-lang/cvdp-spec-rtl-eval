//! ---
//! spec_md: doc/specs/data_width_converter.md
//! tags: [data_width_converter, concatenation, streaming]
//! ---
//!
//! 32->128-bit data width converter
//!
/// Concatenates four 32-bit sequential inputs into a single 128-bit output.
/// Produces a valid output after four consecutive data_valid pulses; supports async active-high reset.
module data_width_converter (
  input logic clk,
  input logic reset,
  input logic [31:0] data_in,
  input logic data_valid,
  output logic [127:0] o_data_out,
  output logic o_data_out_valid
);

  // Internal storage for the running 4-word window
  logic [1:0] count;
  logic [31:0] buf0;
  logic [31:0] buf1;
  logic [31:0] buf2;
  // Registered output visible after the aggregation event
  logic [127:0] out_r;
  logic o_v_r;
  // Drive top-level outputs from internal registers
  assign o_data_out = out_r;
  assign o_data_out_valid = o_v_r;
  always_ff @(posedge clk or posedge reset) begin
    if (reset) begin
      buf0 <= 0;
      buf1 <= 0;
      buf2 <= 0;
      count <= 0;
      o_v_r <= 1'b0;
      out_r <= 0;
    end else begin
      // Asynchronous active-high reset is synthesized from the port's Reset kind
      if (reset) begin
        count <= 0;
        buf0 <= 0;
        buf1 <= 0;
        buf2 <= 0;
        out_r <= 0;
        o_v_r <= 1'b0;
      end else if (data_valid) begin
        // Require four consecutive valid inputs; a gap resets the sequence
        if (count == 0) begin
          buf0 <= data_in;
          count <= 1;
          o_v_r <= 1'b0;
        end else if (count == 1) begin
          buf1 <= data_in;
          count <= 2;
          o_v_r <= 1'b0;
        end else if (count == 2) begin
          buf2 <= data_in;
          count <= 3;
          o_v_r <= 1'b0;
        end else begin
          // count == 3, this is the 4th consecutive valid word
          out_r <= {buf0, buf1, buf2, data_in};
          o_v_r <= 1'b1;
          count <= 0;
        end
      end else begin
        // data_valid gap: discard partial aggregation
        count <= 0;
        o_v_r <= 1'b0;
      end
    end
  end

endmodule

