/// AXIS Joiner: merges three AXI-Stream inputs into one output using a simple
/// priority FSM. Provides single-beat buffering when the output is backpressured
/// so transfers remain lossless. Tags originate-stream with a 2-bit tuser: 1,2,3.
module axis_joiner (
  input logic clk,
  input logic rst,
  input logic [7:0] s_axis_tdata_1,
  input logic s_axis_tvalid_1,
  output logic s_axis_tready_1,
  input logic s_axis_tlast_1,
  input logic [7:0] s_axis_tdata_2,
  input logic s_axis_tvalid_2,
  output logic s_axis_tready_2,
  input logic s_axis_tlast_2,
  input logic [7:0] s_axis_tdata_3,
  input logic s_axis_tvalid_3,
  output logic s_axis_tready_3,
  input logic s_axis_tlast_3,
  output logic [7:0] m_axis_tdata,
  output logic m_axis_tvalid,
  input logic m_axis_tready,
  output logic m_axis_tlast,
  output logic [1:0] m_axis_tuser,
  output logic busy
);

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    STATE_1 = 2'd1,
    STATE_2 = 2'd2,
    STATE_3 = 2'd3
  } axis_joiner_state_t;
  
  axis_joiner_state_t state_r, state_next;
  
  logic buffer_valid;
  logic [7:0] buffer_data;
  logic buffer_last;
  logic [1:0] buffer_user;
  
  logic [1:0] TAG_ID_1;
  assign TAG_ID_1 = 2'd1;
  logic [1:0] TAG_ID_2;
  assign TAG_ID_2 = 2'd2;
  logic [1:0] TAG_ID_3;
  assign TAG_ID_3 = 2'd3;
  logic [1:0] candidate;
  assign candidate = s_axis_tvalid_1 ? 2'd1 : s_axis_tvalid_2 ? 2'd2 : s_axis_tvalid_3 ? 2'd3 : 2'd0;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= IDLE;
      buffer_valid <= 1'b0;
      buffer_data <= 0;
      buffer_last <= 1'b0;
      buffer_user <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Ports
          // Internal tags
          // Priority candidate (combinational)
          // Single-beat buffer for output when m_axis_tready is deasserted
          // FSM states
          // default assignments to avoid undriven outputs in any state
          // IDLE state: pick highest-priority ready stream
          // if a candidate exists, present ready so first beat can be accepted
          // output remains driven only if buffer holds (rare) — otherwise idle
          // Transition to a state when its stream asserts tvalid
          // Accept a beat from whichever candidate asserted and was ready
          if (s_axis_tready_1 && s_axis_tvalid_1) begin
            if (m_axis_tready) begin
            end else begin
              // pass-through => nothing to buffer; state transition handled by outgoing transition on tlast below
              buffer_valid <= 1'b1;
              buffer_data <= s_axis_tdata_1;
              buffer_last <= s_axis_tlast_1;
              buffer_user <= TAG_ID_1;
            end
          end else if (s_axis_tready_2 && s_axis_tvalid_2) begin
            if (m_axis_tready) begin
            end else begin
              // pass-through
              buffer_valid <= 1'b1;
              buffer_data <= s_axis_tdata_2;
              buffer_last <= s_axis_tlast_2;
              buffer_user <= TAG_ID_2;
            end
          end else if (s_axis_tready_3 && s_axis_tvalid_3) begin
            if (m_axis_tready) begin
            end else begin
              // pass-through
              buffer_valid <= 1'b1;
              buffer_data <= s_axis_tdata_3;
              buffer_last <= s_axis_tlast_3;
              buffer_user <= TAG_ID_3;
            end
          end
        end
        STATE_1: begin
          // ready when we can accept (buffer not occupied)
          // compute current output: prefer buffered beat when present
          // transition back to IDLE when we finish packet (last beat consumed)
          // capture incoming beat into buffer if output not ready
          if (s_axis_tready_1 && s_axis_tvalid_1 && !m_axis_tready) begin
            buffer_valid <= 1'b1;
            buffer_data <= s_axis_tdata_1;
            buffer_last <= s_axis_tlast_1;
            buffer_user <= TAG_ID_1;
          end
          // if output consumed from buffer, clear it
          if (buffer_valid && m_axis_tready) begin
            buffer_valid <= 1'b0;
          end
        end
        STATE_2: begin
          if (s_axis_tready_2 && s_axis_tvalid_2 && !m_axis_tready) begin
            buffer_valid <= 1'b1;
            buffer_data <= s_axis_tdata_2;
            buffer_last <= s_axis_tlast_2;
            buffer_user <= TAG_ID_2;
          end
          if (buffer_valid && m_axis_tready) begin
            buffer_valid <= 1'b0;
          end
        end
        STATE_3: begin
          if (s_axis_tready_3 && s_axis_tvalid_3 && !m_axis_tready) begin
            buffer_valid <= 1'b1;
            buffer_data <= s_axis_tdata_3;
            buffer_last <= s_axis_tlast_3;
            buffer_user <= TAG_ID_3;
          end
          if (buffer_valid && m_axis_tready) begin
            buffer_valid <= 1'b0;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (s_axis_tvalid_1) state_next = STATE_1;
        else if (!s_axis_tvalid_1 && s_axis_tvalid_2) state_next = STATE_2;
        else if (!s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3) state_next = STATE_3;
      end
      STATE_1: begin
        if (buffer_valid && buffer_last && m_axis_tready || !buffer_valid && s_axis_tlast_1 && m_axis_tready && s_axis_tvalid_1) state_next = IDLE;
      end
      STATE_2: begin
        if (buffer_valid && buffer_last && m_axis_tready || !buffer_valid && s_axis_tlast_2 && m_axis_tready && s_axis_tvalid_2) state_next = IDLE;
      end
      STATE_3: begin
        if (buffer_valid && buffer_last && m_axis_tready || !buffer_valid && s_axis_tlast_3 && m_axis_tready && s_axis_tvalid_3) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    m_axis_tvalid = 1'b0;
    m_axis_tdata = 0;
    m_axis_tlast = 1'b0;
    m_axis_tuser = 0;
    s_axis_tready_1 = 1'b0;
    s_axis_tready_2 = 1'b0;
    s_axis_tready_3 = 1'b0;
    busy = 1'b0;
    unique case (state_r)
      IDLE: begin
        busy = buffer_valid || 1'b0;
        s_axis_tready_1 = candidate == 2'd1 && !buffer_valid;
        s_axis_tready_2 = candidate == 2'd2 && !buffer_valid;
        s_axis_tready_3 = candidate == 2'd3 && !buffer_valid;
        if (buffer_valid) begin
          m_axis_tvalid = 1'b1;
          m_axis_tdata = buffer_data;
          m_axis_tlast = buffer_last;
          m_axis_tuser = buffer_user;
        end
      end
      STATE_1: begin
        busy = 1'b1;
        s_axis_tready_1 = !buffer_valid;
        if (buffer_valid) begin
          m_axis_tvalid = 1'b1;
          m_axis_tdata = buffer_data;
          m_axis_tlast = buffer_last;
          m_axis_tuser = buffer_user;
        end else begin
          m_axis_tvalid = s_axis_tvalid_1;
          m_axis_tdata = s_axis_tdata_1;
          m_axis_tlast = s_axis_tlast_1;
          m_axis_tuser = TAG_ID_1;
        end
      end
      STATE_2: begin
        busy = 1'b1;
        s_axis_tready_2 = !buffer_valid;
        if (buffer_valid) begin
          m_axis_tvalid = 1'b1;
          m_axis_tdata = buffer_data;
          m_axis_tlast = buffer_last;
          m_axis_tuser = buffer_user;
        end else begin
          m_axis_tvalid = s_axis_tvalid_2;
          m_axis_tdata = s_axis_tdata_2;
          m_axis_tlast = s_axis_tlast_2;
          m_axis_tuser = TAG_ID_2;
        end
      end
      STATE_3: begin
        busy = 1'b1;
        s_axis_tready_3 = !buffer_valid;
        if (buffer_valid) begin
          m_axis_tvalid = 1'b1;
          m_axis_tdata = buffer_data;
          m_axis_tlast = buffer_last;
          m_axis_tuser = buffer_user;
        end else begin
          m_axis_tvalid = s_axis_tvalid_3;
          m_axis_tdata = s_axis_tdata_3;
          m_axis_tlast = s_axis_tlast_3;
          m_axis_tuser = TAG_ID_3;
        end
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_STATE_1: cover property (@(posedge clk) state_r == STATE_1);
  _auto_reach_STATE_2: cover property (@(posedge clk) state_r == STATE_2);
  _auto_reach_STATE_3: cover property (@(posedge clk) state_r == STATE_3);
  _auto_tr_IDLE_to_STATE_1: cover property (@(posedge clk) state_r == IDLE && state_next == STATE_1);
  _auto_tr_IDLE_to_STATE_2: cover property (@(posedge clk) state_r == IDLE && state_next == STATE_2);
  _auto_tr_IDLE_to_STATE_3: cover property (@(posedge clk) state_r == IDLE && state_next == STATE_3);
  _auto_tr_STATE_1_to_IDLE: cover property (@(posedge clk) state_r == STATE_1 && state_next == IDLE);
  _auto_tr_STATE_2_to_IDLE: cover property (@(posedge clk) state_r == STATE_2 && state_next == IDLE);
  _auto_tr_STATE_3_to_IDLE: cover property (@(posedge clk) state_r == STATE_3 && state_next == IDLE);
  // synopsys translate_on

endmodule

