/// AXIS Joiner
/// Merges three AXI-Stream input lanes into a single AXIS output using
/// a simple FSM-based round-robin priority (1 > 2 > 3). Single-word
/// internal buffering holds a beat when m_axis_tready stalls.
module axis_joiner #(
  parameter [1:0] TAG_ID_1 = 2'd1,
  parameter [1:0] TAG_ID_2 = 2'd2,
  parameter [1:0] TAG_ID_3 = 2'd3
) (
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
  
  logic [7:0] out_data;
  logic out_last;
  logic [1:0] out_user;
  logic out_valid;
  logic [7:0] sel_data;
  logic sel_last;
  logic [1:0] sel_user;
  logic sel_valid;
  logic [1:0] active_state;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= STATE_IDLE;
      out_data <= 0;
      out_last <= 1'b0;
      out_user <= 0;
      out_valid <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        STATE_1: begin
          // TAG IDs identify source stream on m_axis_tuser
          // Clock / reset
          // AXIS inputs (stream 1)
          // AXIS inputs (stream 2)
          // AXIS inputs (stream 3)
          // Merged AXIS output
          // Status
          // FSM states
          // Internal single-beat buffer to hold data when m_axis_tready stalls.
          // combinational signals driven in comb (no reset storage)
          // No internal registered m_axis storage here; outputs driven combinationally
          // Default deassert all ready signals (state bodies will enable the active one)
          // Select combinational source when there is no buffered beat
          // choose combinational source based on an "active" state. When idle
          // and an input becomes valid we treat that next-state as active so the
          // selected input can be forwarded combinationally in the same cycle
          // (zero-cycle forwarding from IDLE -> STATE_N).
          // Drive m_axis from buffer when present, otherwise forward selected input
          // Busy when not idle or when buffer holds data
          // ready follows the active_state so IDLE->STATE_N forwarding can
          // present the correct s_axis_tready in the same cycle.
          // no sequential default body
          // IDLE: pick the highest-priority available stream
          // choose nothing in comb; transitions below handle next-state selection
          // priority-ordered transitions
          // No sequential datapath in IDLE; transitions decide next state.
          // STATE_1: forward beats from stream 1 until packet end (tlast)
          // can accept a beat from stream1 if buffer empty or the output is accepted this cycle
          // exit to IDLE when the last beat is accepted. This includes the
          // case where the last beat is accepted from the input and the output
          // is ready in the same cycle (zero-cycle accept); include that
          // condition so the FSM returns to IDLE immediately.
          // Both accepting an input and accepting the output can happen the same cycle.
          if (s_axis_tvalid_1 && s_axis_tready_1 && out_valid && m_axis_tready) begin
            // consume the outgoing beat and immediately capture the incoming beat
            out_data <= s_axis_tdata_1;
            out_last <= s_axis_tlast_1;
            out_user <= TAG_ID_1;
            out_valid <= 1'b1;
          end else if (s_axis_tvalid_1 && s_axis_tready_1) begin
            // capture new incoming beat
            out_data <= s_axis_tdata_1;
            out_last <= s_axis_tlast_1;
            out_user <= TAG_ID_1;
            out_valid <= 1'b1;
          end else if (out_valid && m_axis_tready) begin
            // transmitted a beat, buffer becomes empty
            out_valid <= 1'b0;
          end
        end
        STATE_2: begin
          // STATE_2: forward beats from stream 2 until packet end (tlast)
          if (s_axis_tvalid_2 && s_axis_tready_2 && out_valid && m_axis_tready) begin
            out_data <= s_axis_tdata_2;
            out_last <= s_axis_tlast_2;
            out_user <= TAG_ID_2;
            out_valid <= 1'b1;
          end else if (s_axis_tvalid_2 && s_axis_tready_2) begin
            out_data <= s_axis_tdata_2;
            out_last <= s_axis_tlast_2;
            out_user <= TAG_ID_2;
            out_valid <= 1'b1;
          end else if (out_valid && m_axis_tready) begin
            out_valid <= 1'b0;
          end
        end
        STATE_3: begin
          // STATE_3: forward beats from stream 3 until packet end (tlast)
          if (s_axis_tvalid_3 && s_axis_tready_3 && out_valid && m_axis_tready) begin
            out_data <= s_axis_tdata_3;
            out_last <= s_axis_tlast_3;
            out_user <= TAG_ID_3;
            out_valid <= 1'b1;
          end else if (s_axis_tvalid_3 && s_axis_tready_3) begin
            out_data <= s_axis_tdata_3;
            out_last <= s_axis_tlast_3;
            out_user <= TAG_ID_3;
            out_valid <= 1'b1;
          end else if (out_valid && m_axis_tready) begin
            out_valid <= 1'b0;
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
        else if (!s_axis_tvalid_1 && s_axis_tvalid_2) state_next = STATE_2;
        else if (!s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3) state_next = STATE_3;
      end
      STATE_1: begin
        if (out_valid && m_axis_tready && out_last) state_next = STATE_IDLE;
        else if (s_axis_tvalid_1 && s_axis_tready_1 && s_axis_tlast_1 && m_axis_tready) state_next = STATE_IDLE;
      end
      STATE_2: begin
        if (out_valid && m_axis_tready && out_last) state_next = STATE_IDLE;
        else if (s_axis_tvalid_2 && s_axis_tready_2 && s_axis_tlast_2 && m_axis_tready) state_next = STATE_IDLE;
      end
      STATE_3: begin
        if (out_valid && m_axis_tready && out_last) state_next = STATE_IDLE;
        else if (s_axis_tvalid_3 && s_axis_tready_3 && s_axis_tlast_3 && m_axis_tready) state_next = STATE_IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    s_axis_tready_1 = 1'b0;
    s_axis_tready_2 = 1'b0;
    s_axis_tready_3 = 1'b0;
    sel_data = 0;
    sel_last = 1'b0;
    sel_user = 0;
    sel_valid = 1'b0;
    active_state = state_r;
    if (state_r == STATE_IDLE) begin
      if (s_axis_tvalid_1) begin
        active_state = STATE_1;
      end else if (!s_axis_tvalid_1 && s_axis_tvalid_2) begin
        active_state = STATE_2;
      end else if (!s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3) begin
        active_state = STATE_3;
      end
    end
    if (active_state == STATE_1) begin
      sel_valid = s_axis_tvalid_1;
      sel_data = s_axis_tdata_1;
      sel_last = s_axis_tlast_1;
      sel_user = TAG_ID_1;
    end else if (active_state == STATE_2) begin
      sel_valid = s_axis_tvalid_2;
      sel_data = s_axis_tdata_2;
      sel_last = s_axis_tlast_2;
      sel_user = TAG_ID_2;
    end else if (active_state == STATE_3) begin
      sel_valid = s_axis_tvalid_3;
      sel_data = s_axis_tdata_3;
      sel_last = s_axis_tlast_3;
      sel_user = TAG_ID_3;
    end
    if (out_valid) begin
      m_axis_tvalid = out_valid;
      m_axis_tdata = out_data;
      m_axis_tlast = out_last;
      m_axis_tuser = out_user;
    end else begin
      m_axis_tvalid = sel_valid;
      m_axis_tdata = sel_data;
      m_axis_tlast = sel_last;
      m_axis_tuser = sel_user;
    end
    busy = state_r != STATE_IDLE || out_valid;
    s_axis_tready_1 = 1'b0;
    s_axis_tready_2 = 1'b0;
    s_axis_tready_3 = 1'b0;
    if (active_state == STATE_1) begin
      s_axis_tready_1 = !out_valid || out_valid && m_axis_tready;
    end else if (active_state == STATE_2) begin
      s_axis_tready_2 = !out_valid || out_valid && m_axis_tready;
    end else if (active_state == STATE_3) begin
      s_axis_tready_3 = !out_valid || out_valid && m_axis_tready;
    end
    unique case (state_r)
      STATE_IDLE: begin
      end
      STATE_1: begin
        s_axis_tready_1 = !out_valid || out_valid && m_axis_tready;
        s_axis_tready_2 = 1'b0;
        s_axis_tready_3 = 1'b0;
      end
      STATE_2: begin
        s_axis_tready_1 = 1'b0;
        s_axis_tready_2 = !out_valid || out_valid && m_axis_tready;
        s_axis_tready_3 = 1'b0;
      end
      STATE_3: begin
        s_axis_tready_1 = 1'b0;
        s_axis_tready_2 = 1'b0;
        s_axis_tready_3 = !out_valid || out_valid && m_axis_tready;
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
  _auto_tr_STATE_1_to_STATE_IDLE_1: cover property (@(posedge clk) state_r == STATE_1 && state_next == STATE_IDLE);
  _auto_tr_STATE_2_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_IDLE);
  _auto_tr_STATE_2_to_STATE_IDLE_1: cover property (@(posedge clk) state_r == STATE_2 && state_next == STATE_IDLE);
  _auto_tr_STATE_3_to_STATE_IDLE: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_IDLE);
  _auto_tr_STATE_3_to_STATE_IDLE_1: cover property (@(posedge clk) state_r == STATE_3 && state_next == STATE_IDLE);
  // synopsys translate_on

endmodule

