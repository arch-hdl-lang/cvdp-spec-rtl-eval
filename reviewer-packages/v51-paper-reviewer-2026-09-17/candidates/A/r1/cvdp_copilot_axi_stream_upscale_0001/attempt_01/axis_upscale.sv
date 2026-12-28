//! ---
//! spec_md: doc/specs/axis_upscale.md
//! tags: [axi_stream, upsizer, dfmt]
//! ---
//!
//! AXI-stream single-channel 24->32-bit upsizer with optional data-format
//! enabled sign/bit-extension and a single registered output stage.
/// AXIS upscaler: expands 24-bit s_axis_data to 32-bit m_axis_data.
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
  output logic [0:0] m_axis_valid,
  output logic [31:0] m_axis_data
);

  logic carry_bit;
  logic [7:0] msb_byte;
  logic [23:0] lower24;
  logic [31:0] formatted;
  logic will_accept;
  //! Supports dfmt_enable/dfmt_type/dfmt_se controls. One registered
  //! output stage; synchronous active-low reset (resetn).
  // Internal registered pipeline stage (single-entry FIFO semantics)
  logic stage_valid;
  logic [31:0] stage_data;
  // Combinational formatting of the 24-bit input into 32 bits
  assign carry_bit = dfmt_type ? !s_axis_data[23] : s_axis_data[23];
  assign msb_byte = dfmt_enable && dfmt_se ? carry_bit ? 'hFF : 'h0 : 'h0;
  assign lower24 = dfmt_enable ? {carry_bit, s_axis_data[22:0]} : s_axis_data;
  assign formatted = {msb_byte, lower24};
  // Ready when stage empty or downstream can accept the current output
  assign s_axis_ready = !stage_valid || m_axis_ready;
  // Outputs reflect the registered stage
  assign m_axis_valid = stage_valid;
  assign m_axis_data = stage_data;
  // Synchronous update: accept new input when s_axis_valid && s_axis_ready
  assign will_accept = s_axis_valid && s_axis_ready;
  always_ff @(posedge clk) begin
    if ((!resetn)) begin
      stage_data <= 0;
      stage_valid <= 0;
    end else begin
      // Reset is synchronous active-low: when resetn==0, clear stage
      if (!resetn) begin
        stage_valid <= 0;
        stage_data <= 0;
      end else begin
        // Update valid and data: consume if m_axis_ready; accept new when present
        stage_valid <= stage_valid && !m_axis_ready || will_accept;
        if (will_accept) begin
          stage_data <= formatted;
        end
      end
    end
  end

endmodule

