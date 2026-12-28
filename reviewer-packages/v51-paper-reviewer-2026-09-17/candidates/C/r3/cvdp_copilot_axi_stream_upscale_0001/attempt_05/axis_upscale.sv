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
  // Single registered output stage
  logic m_valid_r;
  logic [31:0] m_data_r;
  // expose registered outputs
  // expose registered outputs; allow zero-cycle pass-through when a new
  // beat is accepted and downstream is ready in the same cycle.
  // If we have a stored beat present use it; otherwise if we're accepting
  // a new beat this cycle and the master is ready, drive that beat
  // combinationally. When neither holds, drive zeros.
  // combinational formatting and ready logic
  logic msb;
  logic forwarded_msb;
  logic [7:0] upper;
  logic [31:0] next_data;
  logic accept_in;
  always_comb begin
    m_axis_valid = m_valid_r || accept_in && m_axis_ready;
    if (m_valid_r) begin
      m_axis_data = m_data_r;
    end else if (accept_in && m_axis_ready) begin
      m_axis_data = next_data;
    end else begin
      m_axis_data = 0;
    end
  end
  always_comb begin
    msb = s_axis_data[23];
    forwarded_msb = dfmt_type ? !msb : msb;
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
    // ready when slot free or downstream accepts this cycle
    s_axis_ready = !m_valid_r || m_axis_ready;
    accept_in = s_axis_valid && s_axis_ready;
  end
  always_ff @(posedge clk) begin
    // synchronous active-low reset
    if (!resetn) begin
      m_data_r <= 0;
      m_valid_r <= 1'b0;
    end else if (accept_in && !m_axis_ready) begin
      // If a new beat is accepted and downstream is NOT ready to accept it
      // this cycle, capture it into the output register and assert valid.
      // If downstream is ready in the same cycle, perform a zero-cycle
      // pass-through (combinationally) and do not set the stored valid bit.
      m_data_r <= next_data;
      m_valid_r <= 1'b1;
    end else if (m_valid_r && m_axis_ready) begin
      // downstream accepted stored beat; clear valid
      m_valid_r <= 1'b0;
    end
  end

endmodule

