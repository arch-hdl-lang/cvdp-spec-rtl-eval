module axis_joiner (
  input  logic        clk,
  input  logic        rst,

  input  logic [7:0]  s_axis_tdata_1,
  input  logic        s_axis_tvalid_1,
  output logic        s_axis_tready_1,
  input  logic        s_axis_tlast_1,

  input  logic [7:0]  s_axis_tdata_2,
  input  logic        s_axis_tvalid_2,
  output logic        s_axis_tready_2,
  input  logic        s_axis_tlast_2,

  input  logic [7:0]  s_axis_tdata_3,
  input  logic        s_axis_tvalid_3,
  output logic        s_axis_tready_3,
  input  logic        s_axis_tlast_3,

  output logic [7:0]  m_axis_tdata,
  output logic        m_axis_tvalid,
  input  logic        m_axis_tready,
  output logic        m_axis_tlast,
  output logic [1:0]  m_axis_tuser,

  output logic        busy
);

  // Tags for sources
  localparam logic [1:0] TAG_ID_1 = 2'h1;
  localparam logic [1:0] TAG_ID_2 = 2'h2;
  localparam logic [1:0] TAG_ID_3 = 2'h3;

  // FSM states
  typedef enum logic [1:0] {STATE_IDLE = 2'd0, STATE_1 = 2'd1, STATE_2 = 2'd2, STATE_3 = 2'd3} state_t;
  state_t state;

  // Simple single-entry buffer for output
  logic        buffer_valid;
  logic [7:0]  buffer_tdata;
  logic        buffer_tlast;
  logic [1:0]  buffer_tuser;

  // Selected input index in combinational logic (1,2,3 or 0 for none)
  logic [1:0]  selected; // 0=no selection, 1/2/3 for streams

  // Combinational selection based on priority
  always_comb begin
    if (s_axis_tvalid_1)
      selected = 2'd1;
    else if (s_axis_tvalid_2)
      selected = 2'd2;
    else if (s_axis_tvalid_3)
      selected = 2'd3;
    else
      selected = 2'd0;
  end

  // Input ready signals: only acknowledge the active/selected stream and only when buffer is free
  assign s_axis_tready_1 = (!buffer_valid) && ((state == STATE_1) || (state == STATE_IDLE && selected == 2'd1));
  assign s_axis_tready_2 = (!buffer_valid) && ((state == STATE_2) || (state == STATE_IDLE && selected == 2'd2));
  assign s_axis_tready_3 = (!buffer_valid) && ((state == STATE_3) || (state == STATE_IDLE && selected == 2'd3));

  // Combinational output mux: prefer buffered data; otherwise forward selected input (zero when none)
  logic out_valid;
  logic [7:0] out_data;
  logic out_last;
  logic [1:0] out_user;

  always_comb begin
    if (buffer_valid) begin
      out_valid = 1'b1;
      out_data  = buffer_tdata;
      out_last  = buffer_tlast;
      out_user  = buffer_tuser;
    end else begin
      case (selected)
        2'd1: begin
          out_valid = s_axis_tvalid_1;
          out_data  = s_axis_tdata_1;
          out_last  = s_axis_tlast_1;
          out_user  = TAG_ID_1;
        end
        2'd2: begin
          out_valid = s_axis_tvalid_2;
          out_data  = s_axis_tdata_2;
          out_last  = s_axis_tlast_2;
          out_user  = TAG_ID_2;
        end
        2'd3: begin
          out_valid = s_axis_tvalid_3;
          out_data  = s_axis_tdata_3;
          out_last  = s_axis_tlast_3;
          out_user  = TAG_ID_3;
        end
        default: begin
          out_valid = 1'b0;
          out_data  = 8'h00;
          out_last  = 1'b0;
          out_user  = 2'h0;
        end
      endcase
    end
  end

  assign m_axis_tdata  = out_data;
  assign m_axis_tvalid = out_valid;
  assign m_axis_tlast  = out_last;
  assign m_axis_tuser  = out_user;

  // busy indicates currently processing or holding data
  assign busy = (state != STATE_IDLE) || buffer_valid;

  // Sequential: handle buffering and state transitions
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state <= STATE_IDLE;
      buffer_valid <= 1'b0;
      buffer_tdata  <= 8'h00;
      buffer_tlast  <= 1'b0;
      buffer_tuser  <= 2'h0;
    end else begin
      // Default: keep current values
      // Handle buffer consumption first
      if (buffer_valid && m_axis_tready) begin
        // buffer consumed
        buffer_valid <= 1'b0;
        if (buffer_tlast) begin
          state <= STATE_IDLE;
        end else begin
          // stay in the same state to continue packet
          state <= state;
        end
      end

      // Accept from inputs when they present data and are ready
      // Only one stream's ready can be asserted at a time because of selected/priority logic
      if (s_axis_tvalid_1 && s_axis_tready_1) begin
        if (m_axis_tready && !buffer_valid) begin
          // immediate pass-through (no buffering)
          if (s_axis_tlast_1)
            state <= STATE_IDLE;
          else
            state <= STATE_1;
        end else begin
          // buffer the data until m_axis ready
          buffer_tdata <= s_axis_tdata_1;
          buffer_tlast <= s_axis_tlast_1;
          buffer_tuser <= TAG_ID_1;
          buffer_valid <= 1'b1;
          state <= STATE_1;
        end
      end else if (s_axis_tvalid_2 && s_axis_tready_2) begin
        if (m_axis_tready && !buffer_valid) begin
          if (s_axis_tlast_2)
            state <= STATE_IDLE;
          else
            state <= STATE_2;
        end else begin
          buffer_tdata <= s_axis_tdata_2;
          buffer_tlast <= s_axis_tlast_2;
          buffer_tuser <= TAG_ID_2;
          buffer_valid <= 1'b1;
          state <= STATE_2;
        end
      end else if (s_axis_tvalid_3 && s_axis_tready_3) begin
        if (m_axis_tready && !buffer_valid) begin
          if (s_axis_tlast_3)
            state <= STATE_IDLE;
          else
            state <= STATE_3;
        end else begin
          buffer_tdata <= s_axis_tdata_3;
          buffer_tlast <= s_axis_tlast_3;
          buffer_tuser <= TAG_ID_3;
          buffer_valid <= 1'b1;
          state <= STATE_3;
        end
      end
      // otherwise keep state/buffer as modified above
    end
  end

endmodule
