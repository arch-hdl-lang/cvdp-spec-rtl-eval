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

  // m_axis driven from buffer
  // Drive outputs only when buffer_valid is set. When not valid, drive
  // a known safe value (zeros) so downstream logic / tests don't sample
  // stale data while tvalid is low.
  assign m_axis_tdata  = buffer_valid ? buffer_tdata  : 8'h00;
  assign m_axis_tvalid = buffer_valid;
  assign m_axis_tlast  = buffer_valid ? buffer_tlast  : 1'b0;
  assign m_axis_tuser  = buffer_valid ? buffer_tuser  : 2'h0;

  // busy indicates currently processing or holding data
  assign busy = (state != STATE_IDLE) || buffer_valid;

  // Combinational next_state is not strictly required; we'll update state in sequential logic
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state <= STATE_IDLE;
      buffer_valid <= 1'b0;
      buffer_tdata  <= 8'h00;
      buffer_tlast  <= 1'b0;
      buffer_tuser  <= 2'h0;
    end else begin
      // Default: maintain state unless transitions below
      // If an input handshake occurs (selected valid & ready), capture into buffer and become that state's owner
      if (selected == 2'd1 && s_axis_tvalid_1 && s_axis_tready_1) begin
        buffer_tdata  <= s_axis_tdata_1;
        buffer_tlast  <= s_axis_tlast_1;
        buffer_tuser  <= TAG_ID_1;
        buffer_valid  <= 1'b1;
        state         <= STATE_1;
      end else if (selected == 2'd2 && s_axis_tvalid_2 && s_axis_tready_2) begin
        buffer_tdata  <= s_axis_tdata_2;
        buffer_tlast  <= s_axis_tlast_2;
        buffer_tuser  <= TAG_ID_2;
        buffer_valid  <= 1'b1;
        state         <= STATE_2;
      end else if (selected == 2'd3 && s_axis_tvalid_3 && s_axis_tready_3) begin
        buffer_tdata  <= s_axis_tdata_3;
        buffer_tlast  <= s_axis_tlast_3;
        buffer_tuser  <= TAG_ID_3;
        buffer_valid  <= 1'b1;
        state         <= STATE_3;
      end else if (m_axis_tready && buffer_valid) begin
        // Output consumed
        // If this was the end of packet, go back to IDLE; otherwise stay in the same state
        if (buffer_tlast) begin
          state <= STATE_IDLE;
        end
        buffer_valid <= 1'b0;
      end else begin
        // No events, keep current state and buffer
        state <= state;
        buffer_valid <= buffer_valid;
      end
    end
  end

endmodule
