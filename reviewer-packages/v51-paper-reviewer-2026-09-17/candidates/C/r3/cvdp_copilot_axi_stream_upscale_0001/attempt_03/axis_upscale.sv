/// ---
/// module: axis_upscale
/// AXI-stream upsizer: 24-bit input -> 32-bit output with optional
/// data-formatting (invert MSB, sign/zero extension) and a single registered
/// output stage. Active-low synchronous reset `resetn` clears output valid/data.
/// ---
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

  // Data-format controls
  // 1 -> invert input MSB when forwarding, 0 -> forward as-is
  // 1 -> replicate forwarded MSB into bits[31:24], 0 -> zero-extend
  // Slave interface (input)
  // Master interface (downstream)
  // Handshake outputs
  // Master outputs
  // Registered output stage implemented explicitly to avoid tool-specific
  // pre-update read semantics. Active-low synchronous reset clears outputs.
  logic m_valid_r;
  logic [31:0] m_data_r;
  // expose registered outputs (driven combinationally from the stored regs)
  // Combinational formatting of an accepted input beat
  logic msb;
  logic forwarded_msb;
  logic [7:0] upper;
  logic [31:0] next_data;
  logic accept_in;
  assign m_axis_valid = m_valid_r;
  assign m_axis_data = m_data_r;
  always_comb begin
    // compute forwarded MSB according to dfmt_type
    msb = s_axis_data[23];
    forwarded_msb = dfmt_type ? !msb : msb;
    // upper byte is either replicated forwarded_msb when dfmt_enable & dfmt_se,
    // or zero otherwise (including dfmt_enable == false)
    if (dfmt_enable) begin
      if (dfmt_se) begin
        upper = {8{forwarded_msb}};
      end else begin
        upper = 8'd0;
      end
    end else begin
      upper = 8'd0;
    end
    next_data = {upper, s_axis_data};
    // ready to accept when the output slot is free, or when downstream will
    // accept the current output this cycle (allow same-cycle handoff). Use
    // the explicit registered valid (m_valid_r) so combinational logic sees
    // the pre-update stored slot value.
    s_axis_ready = !m_valid_r || m_axis_ready;
    accept_in = s_axis_valid && s_axis_ready;
  end
  always_ff @(posedge clk) begin
    // synchronous active-low reset
    if (!resetn) begin
      m_data_r <= 0;
      m_valid_r <= 1'b0;
    end else if (accept_in) begin
      // capture new input when accepted; when downstream accepts current
      // output and no new input arrived, clear valid.
      m_data_r <= next_data;
      m_valid_r <= 1'b1;
    end else if (m_valid_r && m_axis_ready) begin
      m_valid_r <= 1'b0;
    end
  end

endmodule

