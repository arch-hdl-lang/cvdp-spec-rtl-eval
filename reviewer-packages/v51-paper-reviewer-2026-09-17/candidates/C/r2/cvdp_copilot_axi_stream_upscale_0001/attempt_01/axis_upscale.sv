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

  // combinational formatting of incoming slave data
  logic in_msb;
  logic msb_eff;
  logic [23:0] lower_mod;
  logic [7:0] ext;
  logic [31:0] formatted;
  always_comb begin
    // compute intermediates
    in_msb = s_axis_data[23];
    msb_eff = dfmt_type ? ~in_msb : in_msb;
    lower_mod = {msb_eff, s_axis_data[22:0]};
    ext = {8{msb_eff}};
    if (dfmt_enable) begin
      if (dfmt_se) begin
        formatted = {ext, lower_mod};
      end else begin
        formatted = {8'd0, lower_mod};
      end
    end else begin
      formatted = {8'd0, s_axis_data};
    end
  end
  // ready/valid handshake and single registered output stage
  always_ff @(posedge clk) begin
    if ((!resetn)) begin
      m_axis_data <= 0;
      m_axis_valid <= 0;
    end else begin
      // Handle synchronous active-low reset for the registered outputs
      if (resetn == 0) begin
        m_axis_valid <= 0;
        m_axis_data <= 0;
      end else if (!m_axis_valid) begin
        // stage empty: load if input valid
        if (s_axis_valid && (!m_axis_valid || m_axis_ready)) begin
          m_axis_data <= formatted;
          m_axis_valid <= 1;
        end else begin
          m_axis_valid <= 0;
        end
      end else if (m_axis_ready) begin
        // stage occupied
        // downstream accepting current
        if (s_axis_valid && (!m_axis_valid || m_axis_ready)) begin
          // simultaneous accept: new input replaces stage
          m_axis_data <= formatted;
          m_axis_valid <= 1;
        end else begin
          // downstream took data and no new input: clear stage
          m_axis_valid <= 0;
        end
      end else begin
        // downstream not ready: hold current values
        m_axis_valid <= 1;
      end
    end
  end
  // combinational port assignment for s_axis_ready using the live m_axis_valid
  assign s_axis_ready = !m_axis_valid || m_axis_ready;

endmodule

