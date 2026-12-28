// axis_joiner.sv
module axis_joiner(
    input  wire        clk,
    input  wire        rst,
    input  wire [7:0]  s_axis_tdata_1,
    input  wire        s_axis_tvalid_1,
    output wire        s_axis_tready_1,
    input  wire        s_axis_tlast_1,
    input  wire [7:0]  s_axis_tdata_2,
    input  wire        s_axis_tvalid_2,
    output wire        s_axis_tready_2,
    input  wire        s_axis_tlast_2,
    input  wire [7:0]  s_axis_tdata_3,
    input  wire        s_axis_tvalid_3,
    output wire        s_axis_tready_3,
    input  wire        s_axis_tlast_3,
    output wire [7:0]  m_axis_tdata,
    output wire        m_axis_tvalid,
    input  wire        m_axis_tready,
    output wire        m_axis_tlast,
    output wire [1:0]  m_axis_tuser,
    output wire        busy
);

// State encoding
localparam STATE_IDLE = 2'd0;
localparam STATE_1    = 2'd1;
localparam STATE_2    = 2'd2;
localparam STATE_3    = 2'd3;

// Tag IDs
localparam [1:0] TAG_ID_1 = 2'b01; // 0x1
localparam [1:0] TAG_ID_2 = 2'b10; // 0x2
localparam [1:0] TAG_ID_3 = 2'b11; // 0x3

reg [1:0] state;
reg       buffer_valid;
reg [7:0] buffer_tdata;
reg       buffer_tlast;
reg [1:0] buffer_tuser;

// Combinational selection signals
wire sel1_comb = (state == STATE_1) || (state == STATE_IDLE && s_axis_tvalid_1);
wire sel2_comb = (state == STATE_2) || (state == STATE_IDLE && !s_axis_tvalid_1 && s_axis_tvalid_2);
wire sel3_comb = (state == STATE_3) || (state == STATE_IDLE && !s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3);

// Selected source signals
wire selected_valid = sel1_comb ? s_axis_tvalid_1 : (sel2_comb ? s_axis_tvalid_2 : (sel3_comb ? s_axis_tvalid_3 : 1'b0));
wire [7:0] selected_tdata = sel1_comb ? s_axis_tdata_1 : (sel2_comb ? s_axis_tdata_2 : s_axis_tdata_3);
wire selected_tlast = sel1_comb ? s_axis_tlast_1 : (sel2_comb ? s_axis_tlast_2 : s_axis_tlast_3);
wire [1:0] selected_tuser = sel1_comb ? TAG_ID_1 : (sel2_comb ? TAG_ID_2 : TAG_ID_3);

// Ready signals: allow upstream to send when we have no buffered data and the stream is selected
assign s_axis_tready_1 = sel1_comb && !buffer_valid;
assign s_axis_tready_2 = sel2_comb && !buffer_valid;
assign s_axis_tready_3 = sel3_comb && !buffer_valid;

// Output valid/data mux (flow-through when no buffered data)
assign m_axis_tvalid = buffer_valid || selected_valid;
assign m_axis_tdata  = buffer_valid ? buffer_tdata  : selected_tdata;
assign m_axis_tlast  = buffer_valid ? buffer_tlast  : selected_tlast;
assign m_axis_tuser  = buffer_valid ? buffer_tuser  : ( (sel1_comb || sel2_comb || sel3_comb) ? selected_tuser : 2'b00 );

// Handshake signals
wire out_handshake = m_axis_tvalid && m_axis_tready;

// Capture condition: when we have a selected valid beat, no buffer, and output not ready -> store it
wire capture_now = (!buffer_valid) && selected_valid && !m_axis_tready;

// State machine and buffer logic
always @(posedge clk or posedge rst) begin
    if (rst) begin
        state <= STATE_IDLE;
        buffer_valid <= 1'b0;
        buffer_tdata <= 8'd0;
        buffer_tlast <= 1'b0;
        buffer_tuser <= 2'd0;
    end else begin
        // Buffer update
        if (buffer_valid) begin
            // If buffer holds data and output accepts it, consume
            if (m_axis_tready) begin
                buffer_valid <= 1'b0;
            end
        end else begin
            // No buffered data: capture into buffer if source valid but output not ready
            if (capture_now) begin
                buffer_valid <= 1'b1;
                buffer_tdata <= selected_tdata;
                buffer_tlast <= selected_tlast;
                buffer_tuser <= selected_tuser;
            end
        end

        // State transitions
        case (state)
            STATE_IDLE: begin
                if (s_axis_tvalid_1) state <= STATE_1;
                else if (s_axis_tvalid_2) state <= STATE_2;
                else if (s_axis_tvalid_3) state <= STATE_3;
            end
            STATE_1: begin
                // Determine current outgoing tlast: from buffer if present, else from source
                if (out_handshake && (buffer_valid ? buffer_tlast : s_axis_tlast_1)) begin
                    state <= STATE_IDLE;
                end
            end
            STATE_2: begin
                if (out_handshake && (buffer_valid ? buffer_tlast : s_axis_tlast_2)) begin
                    state <= STATE_IDLE;
                end
            end
            STATE_3: begin
                if (out_handshake && (buffer_valid ? buffer_tlast : s_axis_tlast_3)) begin
                    state <= STATE_IDLE;
                end
            end
            default: state <= STATE_IDLE;
        endcase
    end
end

assign busy = (state != STATE_IDLE) || buffer_valid;

endmodule
