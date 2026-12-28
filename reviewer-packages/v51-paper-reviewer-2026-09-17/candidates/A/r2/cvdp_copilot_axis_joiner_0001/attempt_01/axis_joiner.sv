//! ---
//! spec_md: doc/specs/axis_joiner.md
//! tags: [axi_stream, axis_joiner, arbitration]
//! ---
//!
//! 3-to-1 AXIS joiner: merges three AXIS inputs into one AXIS output with
//! simple priority (1, then 2, then 3) arbitration and a single-beat buffer
//! for backpressure. Preserves packet boundaries and emits a 2-bit tuser
//! identifying the source tag (1..3). Active-high async reset.
/// 3-to-1 AXIS joiner (round-robin priority: 1 -> 2 -> 3).
//! Uses an FSM for per-packet selection and a 1-deep buffer when m_axis
//! backpressure stalls the output.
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
  logic [1:0] cur_tag;
  
  logic [1:0] TAG_ID_1;
  assign TAG_ID_1 = 2'd1;
  logic [1:0] TAG_ID_2;
  assign TAG_ID_2 = 2'd2;
  logic [1:0] TAG_ID_3;
  assign TAG_ID_3 = 2'd3;
  logic source_avail_1;
  assign source_avail_1 = sel_is_1 && s_axis_tvalid_1 && !buf_valid;
  logic source_avail_2;
  assign source_avail_2 = sel_is_2 && s_axis_tvalid_2 && !buf_valid;
  logic source_avail_3;
  assign source_avail_3 = sel_is_3 && s_axis_tvalid_3 && !buf_valid;
  logic [7:0] m_axis_tdata_expr;
  assign m_axis_tdata_expr = buf_valid ? buf_data : source_avail_1 ? s_axis_tdata_1 : source_avail_2 ? s_axis_tdata_2 : source_avail_3 ? s_axis_tdata_3 : 0;
  logic m_axis_tlast_expr;
  assign m_axis_tlast_expr = buf_valid ? buf_last : source_avail_1 ? s_axis_tlast_1 : source_avail_2 ? s_axis_tlast_2 : source_avail_3 ? s_axis_tlast_3 : 1'b0;
  logic [1:0] m_axis_tuser_expr;
  assign m_axis_tuser_expr = buf_valid ? cur_tag : source_avail_1 ? TAG_ID_1 : source_avail_2 ? TAG_ID_2 : source_avail_3 ? TAG_ID_3 : 0;
  logic m_axis_tvalid_expr;
  assign m_axis_tvalid_expr = buf_valid || source_avail_1 || source_avail_2 || source_avail_3;
  logic m_accept;
  assign m_accept = m_axis_tvalid_expr && m_axis_tready;
  
  logic sel_is_1;
  logic sel_is_2;
  logic sel_is_3;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= STATE_IDLE;
      buf_valid <= 1'b0;
      buf_data <= 0;
      buf_last <= 1'b0;
      cur_tag <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_1: begin
          // AXIS slave inputs (three independent streams)
          // AXIS master output
          // Status
          // Local TAG IDs as small-width lets to preserve bitwidth
          // Internal single-beat buffer (holds data when m_axis_tready is deasserted)
          // tag for buffered data
          // Selection decode for which stream is currently or next-active (combinational wires)
          // Combinational helpers expressed as top-level lets (fsm scope allowed)
          // Default combinational outputs and defaults
          // default selection cleared; state bodies set these appropriately
          // output defaults driven from expressions
          // ready defaults: only the active/selected source is acknowledged
          // assert ready to the chosen source if local buffer is free
          // Transitions: move into the selected state's transfer logic immediately
          // allow accepting a new beat from stream 1 when buffer empty
          // On accepted output beat that is last, return to IDLE
          // Datapath: capture into buffer if m_axis not ready; consume buffer if ready
          // capture a new word into buffer only if buffer empty and source presents data
          if (!buf_valid && s_axis_tvalid_1 && s_axis_tready_1 && !m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_1;
            buf_last <= s_axis_tlast_1;
            cur_tag <= TAG_ID_1;
          end
          // If buffer holds data and m_axis accepts, clear buffer
          if (buf_valid && m_axis_tready) begin
            buf_valid <= 1'b0;
          end
        end
        STATE_2: begin
          if (!buf_valid && s_axis_tvalid_2 && s_axis_tready_2 && !m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_2;
            buf_last <= s_axis_tlast_2;
            cur_tag <= TAG_ID_2;
          end
          if (buf_valid && m_axis_tready) begin
            buf_valid <= 1'b0;
          end
        end
        STATE_3: begin
          if (!buf_valid && s_axis_tvalid_3 && s_axis_tready_3 && !m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_3;
            buf_last <= s_axis_tlast_3;
            cur_tag <= TAG_ID_3;
          end
          if (buf_valid && m_axis_tready) begin
            buf_valid <= 1'b0;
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
        if (sel_is_1) state_next = STATE_1;
        else if (sel_is_2) state_next = STATE_2;
        else if (sel_is_3) state_next = STATE_3;
      end
      STATE_1: begin
        if (m_accept && (buf_valid ? buf_last : s_axis_tlast_1)) state_next = STATE_IDLE;
        else if (!(m_accept && (buf_valid ? buf_last : s_axis_tlast_1))) state_next = STATE_1;
      end
      STATE_2: begin
        if (m_accept && (buf_valid ? buf_last : s_axis_tlast_2)) state_next = STATE_IDLE;
        else if (!(m_accept && (buf_valid ? buf_last : s_axis_tlast_2))) state_next = STATE_2;
      end
      STATE_3: begin
        if (m_accept && (buf_valid ? buf_last : s_axis_tlast_3)) state_next = STATE_IDLE;
        else if (!(m_accept && (buf_valid ? buf_last : s_axis_tlast_3))) state_next = STATE_3;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    sel_is_1 = 1'b0;
    sel_is_2 = 1'b0;
    sel_is_3 = 1'b0;
    m_axis_tdata = m_axis_tdata_expr;
    m_axis_tvalid = m_axis_tvalid_expr;
    m_axis_tlast = m_axis_tlast_expr;
    m_axis_tuser = m_axis_tuser_expr;
    s_axis_tready_1 = 1'b0;
    s_axis_tready_2 = 1'b0;
    s_axis_tready_3 = 1'b0;
    busy = 1'b0;
    unique case (state_r)
      STATE_IDLE: begin
        sel_is_1 = s_axis_tvalid_1;
        sel_is_2 = !s_axis_tvalid_1 && s_axis_tvalid_2;
        sel_is_3 = !s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3;
        s_axis_tready_1 = sel_is_1 && !buf_valid;
        s_axis_tready_2 = sel_is_2 && !buf_valid;
        s_axis_tready_3 = sel_is_3 && !buf_valid;
        busy = sel_is_1 || sel_is_2 || sel_is_3;
      end
      STATE_1: begin
        sel_is_1 = 1'b1;
        s_axis_tready_1 = !buf_valid;
        busy = 1'b1;
      end
      STATE_2: begin
        sel_is_2 = 1'b1;
        s_axis_tready_2 = !buf_valid;
        busy = 1'b1;
      end
      STATE_3: begin
        sel_is_3 = 1'b1;
        s_axis_tready_3 = !buf_valid;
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
  _auto_tr_STATE_1_to_STATE_1: cover property (@(posedge clk) state_r == STATE_1 && state_next == STATE_1);
  _auto_tr_STATE_2_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_IDLE);
  _auto_tr_STATE_2_to_STATE_2: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_2);
  _auto_tr_STATE_3_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_IDLE);
  _auto_tr_STATE_3_to_STATE_3: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_3);
  // synopsys translate_on

endmodule

