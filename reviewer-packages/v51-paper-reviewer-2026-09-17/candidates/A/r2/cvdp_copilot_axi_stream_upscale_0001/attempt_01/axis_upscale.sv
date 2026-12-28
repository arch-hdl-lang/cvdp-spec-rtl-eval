//! ---
//! spec_md: doc/specs/axis_upscale.md
//! tags: [axis, upsizer, axi_stream]
//! ---
//!
//! AXI-stream 24->32-bit upsizer with optional data-formatting (inversion + sign extension)
/// AXIS upscaler: accepts 24-bit s_axis_data and emits 32-bit m_axis_data with a
/// single registered output stage. Formatting (msb invert / sign-extend) is applied
/// when dfmt_enable is asserted; synchronous active-low reset clears the output.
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

  logic msb_modified;
  logic [23:0] lower24;
  logic [7:0] upper8;
  logic [31:0] formatted;
  logic accept;
  // data-format control
  // 1 = invert MSB before carrying, 0 = pass MSB through
  // 1 = sign-extend (replicate MSB), 0 = zero-extend
  // AXI-stream slave (input)
  // AXI-stream master (output)
  // Registered output stage and internal state
  logic m_valid_r;
  logic [31:0] m_data_r;
  // Combinational formatting logic
  assign msb_modified = dfmt_enable ? dfmt_type ? !s_axis_data[23] : s_axis_data[23] : s_axis_data[23];
  assign lower24 = dfmt_enable ? {msb_modified, s_axis_data[22:0]} : s_axis_data;
  assign upper8 = dfmt_enable ? dfmt_se ? {8{msb_modified}} : 0 : 0;
  assign formatted = {upper8, lower24};
  // accept combinational
  assign accept = s_axis_valid && (!m_valid_r || m_axis_ready);
  // Handshake: ready when output register is free or the downstream can accept
  assign s_axis_ready = !m_valid_r || m_axis_ready;
  // Expose registered outputs
  assign m_axis_valid = m_valid_r;
  assign m_axis_data = m_data_r;
  always_ff @(posedge clk) begin
    if ((!resetn)) begin
      m_data_r <= 0;
      m_valid_r <= 0;
    end else begin
      if (accept) begin
        // capture incoming (formatted) data into the registered output stage
        m_data_r <= formatted;
        m_valid_r <= 1;
      end else if (m_valid_r && m_axis_ready) begin
        // when no new accept, if master accepted the pending beat this cycle, clear
        m_valid_r <= 0;
      end
    end
  end

endmodule

