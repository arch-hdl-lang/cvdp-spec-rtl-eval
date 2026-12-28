// axis_joiner.sv
// Merges three AXIS inputs into one AXIS output with round-robin priority (1>2>3)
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

// State encoding
localparam logic [1:0]
    STATE_IDLE = 2'd0,
    STATE_1    = 2'd1,
    STATE_2    = 2'd2,
    STATE_3    = 2'd3;

// Tag IDs (2-bit)
localparam logic [1:0]
    TAG_ID_1 = 2'b01,
    TAG_ID_2 = 2'b10,
    TAG_ID_3 = 2'b11;

logic [1:0] current_state, next_state;

// One-deep buffer / output registers
logic [7:0] m_data_reg, m_data_next;
logic       m_valid_reg, m_valid_next;
logic       m_last_reg, m_last_next;
logic [1:0] m_user_reg, m_user_next;

// Determine selection when idle (priority 1 > 2 > 3)
logic [1:0] chosen_when_idle;
assign chosen_when_idle = s_axis_tvalid_1 ? STATE_1 :
                           s_axis_tvalid_2 ? STATE_2 :
                           s_axis_tvalid_3 ? STATE_3 : STATE_IDLE;

// Active state used to drive tready outputs combinationally (allows immediate ready in IDLE)
logic [1:0] active_state_for_ready;
assign active_state_for_ready = (current_state == STATE_IDLE) ? chosen_when_idle : current_state;

// s_axis tready logic: only active/selected stream driven
logic s_accept_1, s_accept_2, s_accept_3;
assign s_axis_tready_1 = (active_state_for_ready == STATE_1) && (!m_valid_reg || m_axis_tready);
assign s_axis_tready_2 = (active_state_for_ready == STATE_2) && (!m_valid_reg || m_axis_tready);
assign s_axis_tready_3 = (active_state_for_ready == STATE_3) && (!m_valid_reg || m_axis_tready);

assign s_accept_1 = s_axis_tvalid_1 && s_axis_tready_1;
assign s_accept_2 = s_axis_tvalid_2 && s_axis_tready_2;
assign s_accept_3 = s_axis_tvalid_3 && s_axis_tready_3;

// Identify accepts for the currently selected stream
logic s_accept_current;

always_comb begin
    s_accept_current = 1'b0;
    case (active_state_for_ready)
        STATE_1: s_accept_current = s_accept_1;
        STATE_2: s_accept_current = s_accept_2;
        STATE_3: s_accept_current = s_accept_3;
        default: s_accept_current = 1'b0;
    endcase
end

// Next state logic
always_comb begin
    next_state = current_state;
    if (current_state == STATE_IDLE) begin
        if (chosen_when_idle != STATE_IDLE) begin
            next_state = chosen_when_idle;
        end else begin
            next_state = STATE_IDLE;
        end
    end else begin
        // If current state's packet completes (accepted last beat), go idle
        case (current_state)
            STATE_1: if (s_accept_1 && s_axis_tlast_1) next_state = STATE_IDLE;
            STATE_2: if (s_accept_2 && s_axis_tlast_2) next_state = STATE_IDLE;
            STATE_3: if (s_accept_3 && s_axis_tlast_3) next_state = STATE_IDLE;
            default: next_state = STATE_IDLE;
        endcase
    end
end

// Data path update
always_comb begin
    // defaults
    m_valid_next = m_valid_reg;
    m_data_next  = m_data_reg;
    m_last_next  = m_last_reg;
    m_user_next  = m_user_reg;

    // If we accept new data from the currently active stream and the master is
    // not ready, load it into the internal buffer. If the master is ready at
    // the time of accept, the beat is passed through and should not be
    // retained in the buffer (avoid spurious duplicates).
    if (s_accept_current && !m_axis_tready) begin
        case (active_state_for_ready)
            STATE_1: begin
                m_data_next = s_axis_tdata_1;
                m_last_next = s_axis_tlast_1;
                m_user_next = TAG_ID_1;
            end
            STATE_2: begin
                m_data_next = s_axis_tdata_2;
                m_last_next = s_axis_tlast_2;
                m_user_next = TAG_ID_2;
            end
            STATE_3: begin
                m_data_next = s_axis_tdata_3;
                m_last_next = s_axis_tlast_3;
                m_user_next = TAG_ID_3;
            end
            default: begin end
        endcase
    end

    // Valid next: keep buffered data when master not ready, or set buffer
    // when we accepted data while master was not ready. Do not set the buffer
    // simply because we accepted and the master was ready (pass-through case).
    m_valid_next = (m_valid_reg && !m_axis_tready) || (s_accept_current && !m_axis_tready);
end

// Sequential registers and state update
always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
        current_state <= STATE_IDLE;
        m_valid_reg   <= 1'b0;
        m_data_reg    <= 8'h00;
        m_last_reg    <= 1'b0;
        m_user_reg    <= 2'b00;
    end else begin
        current_state <= next_state;
        m_valid_reg   <= m_valid_next;
        m_data_reg    <= m_data_next;
        m_last_reg    <= m_last_next;
        m_user_reg    <= m_user_next;
    end
end

// Selected input signals (based on active_state_for_ready)
logic [7:0] selected_data;
logic       selected_valid;
logic       selected_last;
logic [1:0] selected_user;

always_comb begin
    selected_data  = 8'h00;
    selected_valid = 1'b0;
    selected_last  = 1'b0;
    selected_user  = 2'b00;
    case (active_state_for_ready)
        STATE_1: begin
            selected_data  = s_axis_tdata_1;
            selected_valid = s_axis_tvalid_1;
            selected_last  = s_axis_tlast_1;
            selected_user  = TAG_ID_1;
        end
        STATE_2: begin
            selected_data  = s_axis_tdata_2;
            selected_valid = s_axis_tvalid_2;
            selected_last  = s_axis_tlast_2;
            selected_user  = TAG_ID_2;
        end
        STATE_3: begin
            selected_data  = s_axis_tdata_3;
            selected_valid = s_axis_tvalid_3;
            selected_last  = s_axis_tlast_3;
            selected_user  = TAG_ID_3;
        end
        default: begin end
    endcase
end

// Output assignments with pass-through when buffer empty.
assign m_axis_tdata  = m_valid_reg ? m_data_reg : selected_data;
assign m_axis_tvalid = m_valid_reg ? 1'b1 : selected_valid;
assign m_axis_tlast  = m_valid_reg ? m_last_reg  : selected_last;
assign m_axis_tuser  = m_valid_reg ? m_user_reg  : selected_user;

// Busy signal: active when not idle or when buffered data exists
assign busy = (current_state != STATE_IDLE) || m_valid_reg;

endmodule
