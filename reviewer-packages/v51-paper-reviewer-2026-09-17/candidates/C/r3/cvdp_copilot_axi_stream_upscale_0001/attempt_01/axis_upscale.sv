/// ---
/// module: axis_upscale
/// Simple AXI-stream upsizer: 24-bit input -> 32-bit output with optional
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
  // Registered master outputs (single-cycle pipeline stage)
  // Internal stored output (one logical slot) — reset via resetn (sync, low)
  logic valid_r;
  logic [31:0] data_r;
  // Combinational formatting of an accepted input beat
  logic msb;
  logic forwarded_msb;
  logic [7:0] upper;
  logic [31:0] next_data;
  logic accept_in;
  always_comb begin
    // compute upper byte depending on data-format controls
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
    // accept the current output this cycle (allow same-cycle handoff)
    s_axis_ready = !valid_r || m_axis_ready;
    accept_in = s_axis_valid && s_axis_ready;
  end
  always_ff @(posedge clk) begin
    if ((!resetn)) begin
      data_r <= 0;
      m_axis_data <= 0;
      m_axis_valid <= 1'b0;
      valid_r <= 1'b0;
    end else begin
      // expose the current stored outputs to the pipe_reg ports (they sample
      // pre-update values and present them to the outside world)
      m_axis_valid <= valid_r;
      m_axis_data <= data_r;
      // update the stored slot: capture new input when accepted; clear the
      // slot when downstream accepted it and no new input was captured
      if (accept_in) begin
        data_r <= next_data;
        valid_r <= 1'b1;
      end else if (valid_r && m_axis_ready) begin
        // master accepted the current output and no new input was accepted
        valid_r <= 1'b0;
      end
    end
  end

endmodule

