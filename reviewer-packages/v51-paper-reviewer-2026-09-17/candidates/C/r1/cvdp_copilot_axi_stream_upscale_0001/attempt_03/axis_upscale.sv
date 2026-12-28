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
  logic carry_bit;
  logic [7:0] upper;
  logic [31:0] formatted;
  logic push;
  logic pop;
  // ports
  // Single-cycle registered output stage.
  logic out_valid;
  logic [31:0] out_data;
  // Combinational formatting logic
  assign msb_in = s_axis_data[23];
  // compute carry bit only when dfmt_enable; otherwise 0
  // avoid nested ternary: explicit boolean expression
  assign carry_bit = dfmt_enable && (dfmt_type && !msb_in || !dfmt_type && msb_in);
  assign upper = dfmt_enable && dfmt_se && carry_bit ? 'hFF : 'h0;
  assign formatted = {upper, s_axis_data};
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

