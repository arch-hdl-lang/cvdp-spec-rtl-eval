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

  logic msb_in;
  logic res_msb;
  logic [7:0] upper;
  logic [22:0] low23;
  logic [0:0] msb_bit;
  logic [23:0] low24;
  logic [31:0] formatted;
  logic push;
  logic pop;
  // ports
  // Single-cycle registered output stage.
  logic out_valid;
  logic [31:0] out_data;
  // Combinational formatting logic
  assign msb_in = s_axis_data[23];
  // compute the resulting MSB: when dfmt_enable is asserted the
  // MSB may be inverted according to dfmt_type; otherwise keep input MSB.
  assign res_msb = dfmt_enable ? dfmt_type ? !msb_in : msb_in : msb_in;
  // upper 8 bits are either all ones or zeros when sign-extension is enabled.
  assign upper = dfmt_enable && dfmt_se && res_msb ? 'hFF : 'h0;
  // lower 24 bits are the input payload with bit[23] replaced by res_msb
  // when formatting is enabled (otherwise unchanged). Build explicitly
  // to avoid bit-slice arithmetic pitfalls on some backends.
  assign low23 = s_axis_data[22:0];
  assign msb_bit = res_msb ? 1 : 0;
  assign low24 = {msb_bit, low23};
  assign formatted = {upper, low24};
  // handshake helpers
  assign push = s_axis_valid && s_axis_ready;
  assign pop = out_valid && m_axis_ready;
  // Handshake combinational outputs
  assign s_axis_ready = !out_valid || m_axis_ready;
  assign m_axis_valid = out_valid;
  assign m_axis_data = out_data;
  always_ff @(posedge clk) begin
    // Active-low synchronous reset at the clock edge
    if (!resetn) begin
      out_valid <= 1'b0;
      out_data <= 0;
    end else if (push) begin
      // prefer pushing new data when both push and pop happen in same cycle
      out_valid <= 1'b1;
      out_data <= formatted;
    end else if (pop) begin
      out_valid <= 1'b0;
    end
  end

endmodule

