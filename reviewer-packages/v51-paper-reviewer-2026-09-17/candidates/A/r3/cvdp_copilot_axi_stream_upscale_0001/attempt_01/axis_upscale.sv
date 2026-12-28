//! ---
//! spec_md: doc/specs/axis_upscale.md
//! tags: [axi_stream, upsizer, sign_extend]
//! ---
//!
//! Upsize 24-bit AXI-stream payloads to 32-bit with optional MSB inversion
//! and sign/zero extension controlled by dfmt_enable/dfmt_type/dfmt_se.
/// AXI stream upscaler (24 -> 32 bits) with one registered output stage.
/// Applies optional MSB inversion (dfmt_type) and sign extension (dfmt_se)
/// when dfmt_enable is asserted. Synchronous active-low reset clears outputs.
module axis_upscale (
  input logic clk,
  input logic resetn,
  input logic dfmt_enable,
  input logic dfmt_type,
  input logic dfmt_se,
  input logic s_axis_valid,
  input logic [23:0] s_axis_data,
  input logic m_axis_ready,
  output logic s_axis_ready,
  output logic m_axis_valid,
  output logic [31:0] m_axis_data
);

  logic msb;
  logic fbit;
  logic [7:0] upper;
  logic [23:0] lower;
  logic [7:0] zero8;
  logic [31:0] formatted;
  logic accept;
  // Internal single-element buffer that feeds the registered output stage.
  logic buf_valid;
  logic [31:0] buf_data;
  // Combinational: when new input can be accepted this cycle. The buffer
  // can accept when empty, or when it holds data that the downstream
  // master is ready to consume (allowing read-then-write in the same cycle).
  assign s_axis_ready = !buf_valid || buf_valid && m_axis_ready;
  // Compute the formatted 32-bit word from the 24-bit slave input.
  assign msb = s_axis_data[23];
  assign fbit = dfmt_type ? !msb : msb;
  assign upper = dfmt_se ? {8{fbit}} : 0;
  assign lower = {fbit, s_axis_data[22:0]};
  assign zero8 = 0;
  assign formatted = dfmt_enable ? {upper, lower} : {zero8, s_axis_data};
  assign accept = s_axis_valid && s_axis_ready;
  always_ff @(posedge clk) begin
    // Synchronous active-low reset: when resetn==0, clear state and outputs.
    if (!resetn) begin
      buf_valid <= 1'b0;
      buf_data <= 0;
      m_axis_data <= 0;
      m_axis_valid <= 1'b0;
    end else begin
      // Drive the registered outputs (visible next cycle) from the buffer.
      m_axis_data <= buf_data;
      m_axis_valid <= buf_valid;
      // Accept new input into the buffer when `accept` is true. If the
      // downstream accepted the current buffered word (buf_valid && m_axis_ready)
      // and no new input arrives, the buffer will be cleared.
      if (accept) begin
        buf_data <= formatted;
        buf_valid <= 1'b1;
      end else if (buf_valid && m_axis_ready) begin
        buf_valid <= 1'b0;
      end
    end
  end

endmodule

