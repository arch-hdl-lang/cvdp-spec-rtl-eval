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
    STATE_IDLE = 2'd0,
    STATE_1 = 2'd1,
    STATE_2 = 2'd2,
    STATE_3 = 2'd3
  } axis_joiner_state_t;
  
  axis_joiner_state_t state_r, state_next;
  
  logic buf_valid;
  logic [7:0] buf_data;
  logic buf_last;
  logic [1:0] buf_src;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= STATE_IDLE;
      buf_valid <= 1'b0;
      buf_data <= 0;
      buf_last <= 1'b0;
      buf_src <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_1: begin
          // Ports
          // Internal buffer for one-beat temporary storage when m_axis_tready deasserts
          // 1,2,3 encoded
          // FSM states
          // helper signals were inlined per-state to avoid multi-driver comb conflicts
          // default outputs
          // Arbitration defaults
          // Accept an incoming beat immediately into buffer if m_axis not ready (store one beat)
          // default: if some stream asserted valid and ready, move to its state on next cycle via transition above
          // nothing to update in idle
          // Active stream 1: allow one-beat buffering when buffer empty
          // output valid if either buffered beat from this stream exists or current input is valid
          // Transition back to IDLE when the last beat of the packet is transferred to m_axis
          // We can observe transfer in the same combinational cycle: m_axis_tvalid && m_axis_tready
          // transition condition checked below
          // Capture incoming beat into buffer when upstream provides it and buffer empty
          if (s_axis_tvalid_1 && s_axis_tready_1) begin
            if (!m_axis_tready) begin
              buf_valid <= 1'b1;
              buf_data <= s_axis_tdata_1;
              buf_last <= s_axis_tlast_1;
              buf_src <= 1;
            end
          end
          // Consume buffered beat when m_axis handshake occurs
          if (m_axis_tvalid && m_axis_tready) begin
            if (buf_valid && buf_src == 1) begin
              buf_valid <= 1'b0;
            end
          end
        end
        STATE_2: begin
          // transition condition checked below
          if (s_axis_tvalid_2 && s_axis_tready_2) begin
            if (!m_axis_tready) begin
              buf_valid <= 1'b1;
              buf_data <= s_axis_tdata_2;
              buf_last <= s_axis_tlast_2;
              buf_src <= 2;
            end
          end
          if (m_axis_tvalid && m_axis_tready) begin
            if (buf_valid && buf_src == 2) begin
              buf_valid <= 1'b0;
            end
          end
        end
        STATE_3: begin
          // transition condition checked below
          if (s_axis_tvalid_3 && s_axis_tready_3) begin
            if (!m_axis_tready) begin
              buf_valid <= 1'b1;
              buf_data <= s_axis_tdata_3;
              buf_last <= s_axis_tlast_3;
              buf_src <= 3;
            end
          end
          if (m_axis_tvalid && m_axis_tready) begin
            if (buf_valid && buf_src == 3) begin
              buf_valid <= 1'b0;
            end
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      STATE_IDLE: begin
        if (s_axis_tvalid_1) state_next = STATE_1;
        else if (s_axis_tvalid_2 && !s_axis_tvalid_1) state_next = STATE_2;
        else if (s_axis_tvalid_3 && !s_axis_tvalid_1 && !s_axis_tvalid_2) state_next = STATE_3;
      end
      STATE_1: begin
        if (m_axis_tvalid && m_axis_tready && m_axis_tlast) state_next = STATE_IDLE;
      end
      STATE_2: begin
        if (m_axis_tvalid && m_axis_tready && m_axis_tlast) state_next = STATE_IDLE;
      end
      STATE_3: begin
        if (m_axis_tvalid && m_axis_tready && m_axis_tlast) state_next = STATE_IDLE;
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
      STATE_IDLE: begin
        busy = 1'b0;
      end
      STATE_1: begin
        s_axis_tready_1 = !buf_valid;
        m_axis_tvalid = buf_valid && buf_src == 1 || s_axis_tvalid_1;
        m_axis_tdata = buf_valid && buf_src == 1 ? buf_data : s_axis_tdata_1;
        m_axis_tlast = buf_valid && buf_src == 1 ? buf_last : s_axis_tlast_1;
        m_axis_tuser = 2'd1;
        busy = 1'b1;
      end
      STATE_2: begin
        s_axis_tready_2 = !buf_valid;
        m_axis_tvalid = buf_valid && buf_src == 2 || s_axis_tvalid_2;
        m_axis_tdata = buf_valid && buf_src == 2 ? buf_data : s_axis_tdata_2;
        m_axis_tlast = buf_valid && buf_src == 2 ? buf_last : s_axis_tlast_2;
        m_axis_tuser = 2'd2;
        busy = 1'b1;
      end
      STATE_3: begin
        s_axis_tready_3 = !buf_valid;
        m_axis_tvalid = buf_valid && buf_src == 3 || s_axis_tvalid_3;
        m_axis_tdata = buf_valid && buf_src == 3 ? buf_data : s_axis_tdata_3;
        m_axis_tlast = buf_valid && buf_src == 3 ? buf_last : s_axis_tlast_3;
        m_axis_tuser = 2'd3;
        busy = 1'b1;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_IDLE);
  _auto_reach_STATE_1: cover property (@(posedge clk) state_r == STATE_1);
  _auto_reach_STATE_2: cover property (@(posedge clk) state_r == STATE_2);
  _auto_reach_STATE_3: cover property (@(posedge clk) state_r == STATE_3);
  _auto_tr_STATE_IDLE_to_STATE_1: cover property (@(posedge clk) state_r == STATE_IDLE && state_next == STATE_1);
  _auto_tr_STATE_IDLE_to_STATE_2: cover property (@(posedge clk) state_r == STATE_IDLE && state_next == STATE_2);
  _auto_tr_STATE_IDLE_to_STATE_3: cover property (@(posedge clk) state_r == STATE_IDLE && state_next == STATE_3);
  _auto_tr_STATE_1_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_1 && state_next == STATE_IDLE);
  _auto_tr_STATE_2_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_IDLE);
  _auto_tr_STATE_3_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_IDLE);
  // synopsys translate_on

endmodule

