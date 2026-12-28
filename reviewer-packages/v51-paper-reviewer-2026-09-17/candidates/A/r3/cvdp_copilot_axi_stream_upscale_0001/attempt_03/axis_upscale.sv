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
  /// Single-stage registered output (stage) that holds an accepted beat
  /// until the master accepts it. s_axis_ready is deasserted when stage
  /// is occupied to prevent zero-cycle bypass or duplication.
  logic stage_valid;
  logic [31:0] stage_data;
  // Combinational ready: accept only when stage is free.
  assign s_axis_ready = !stage_valid;
  // Formatting: compute fbit (optionally inverted MSB), upper replication,
  // and the 32-bit formatted word.
  assign msb = s_axis_data[23];
  assign fbit = dfmt_type ? !msb : msb;
  assign upper = dfmt_se ? {8{fbit}} : 0;
  assign lower = {fbit, s_axis_data[22:0]};
  assign zero8 = 0;
  assign formatted = dfmt_enable ? {upper, lower} : {zero8, s_axis_data};
  assign accept = s_axis_valid && s_axis_ready;
  always_ff @(posedge clk) begin
    if ((!resetn)) begin
      stage_data <= 0;
      stage_valid <= 1'b0;
    end else begin
      // Default: drive registered outputs from the stage.
      if (accept) begin
        // On accept, capture the formatted word into the stage and also
        // drive the registered outputs next cycle so the new beat appears
        // on m_axis_data/m_axis_valid without a zero-cycle bypass.
        stage_data <= formatted;
        stage_valid <= 1'b1;
      end else if (stage_valid && m_axis_ready) begin
        // Master accepted the staged beat this cycle; clear the stage and
        // deassert the output in the next cycle.
        stage_valid <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    m_axis_data <= stage_data;
    m_axis_valid <= stage_valid;
    if (accept) begin
      m_axis_data <= formatted;
      m_axis_valid <= 1'b1;
    end else if (stage_valid && m_axis_ready) begin
      m_axis_valid <= 1'b0;
    end
  end

endmodule

