// packet_controller.sv
module packet_controller(
    input  logic        clk,
    input  logic        rst, // active-high async

    input  logic        rx_valid_i,
    input  logic [7:0]  rx_data_8_i,

    input  logic        tx_done_tick_i,
    output logic        tx_start_o,
    output logic [7:0]  tx_data_8_o
);

    // FSM states
    localparam logic [2:0] S_IDLE = 3'd0;
    localparam logic [2:0] S_GOT_8_BYTES = 3'd1;
    localparam logic [2:0] S_RECV_CHECKSUM = 3'd2;
    localparam logic [2:0] S_BUILD_RESPONSE = 3'd3;
    localparam logic [2:0] S_SEND_FIRST_BYTE = 3'd4;
    localparam logic [2:0] S_RESPONSE_READY = 3'd5;

    logic [2:0] state, next_state;

    // RX buffer: store 8 bytes
    logic [7:0] rx_buf [0:7];
    logic [2:0] rx_cnt; // index 0..7

    // flags
    logic got_8;

    // parsed fields
    logic [15:0] hdr_in;
    logic [15:0] num1, num2;
    logic [7:0] opcode;

    // checksum computation
    logic [15:0] sum8; // accumulate

    // response packet (5 bytes) - combinational build and registered storage
    logic [7:0] resp [0:4]; // combinational during build
    logic [7:0] resp_reg [0:4]; // stored response used during transmission
    logic [2:0] resp_idx; // 0..5
    logic [2:0] resp_len;

    // transmission control
    logic sending;
    logic tx_done_sync;
    logic tx_done_prev;

    // temporary results used during combinational build
    logic [15:0] result;
    logic [7:0] s4;
    integer i;
    integer jj;

    // Sequential logic: rx buffering, tx_done pulse detect, FSM state and control
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_cnt <= 3'd0;
            got_8 <= 1'b0;
            // clear buffer
            rx_buf[0] <= 8'd0; rx_buf[1] <= 8'd0; rx_buf[2] <= 8'd0; rx_buf[3] <= 8'd0;
            rx_buf[4] <= 8'd0; rx_buf[5] <= 8'd0; rx_buf[6] <= 8'd0; rx_buf[7] <= 8'd0;

            state <= S_IDLE;

            tx_done_prev <= 1'b0;
            tx_done_sync <= 1'b0;

            sending <= 1'b0;
            resp_idx <= 3'd0;
            tx_start_o <= 1'b0;
            tx_data_8_o <= 8'd0;
            // clear registered response
            resp_reg[0] <= 8'd0; resp_reg[1] <= 8'd0; resp_reg[2] <= 8'd0;
            resp_reg[3] <= 8'd0; resp_reg[4] <= 8'd0;
        end else begin
            // receive bytes when valid
            if (rx_valid_i) begin
                if (!got_8) begin
                    rx_buf[rx_cnt] <= rx_data_8_i;
                    if (rx_cnt == 3'd7) begin
                        got_8 <= 1'b1;
                        rx_cnt <= 3'd0; // wrap/prepare for next packet
                    end else begin
                        rx_cnt <= rx_cnt + 3'd1;
                    end
                end
            end

            // detect rising edge of tx_done_tick_i
            tx_done_prev <= tx_done_tick_i;
            tx_done_sync <= (tx_done_tick_i && !tx_done_prev);

            // FSM state update
            state <= next_state;

            // transmission handling
            // if we are about to enter the send state, start transmission this
            // cycle by asserting tx_start_o and presenting the first byte.
            // Also capture the combinationally-built response into registers
            // so it remains stable for the rest of the transmission.
            if (next_state == S_SEND_FIRST_BYTE) begin
                // latch the response into registers (non-blocking) so later
                // cycles can reference resp_reg regardless of combinational
                // 'resp' being cleared by the FSM state.
                resp_reg[0] <= resp[0];
                resp_reg[1] <= resp[1];
                resp_reg[2] <= resp[2];
                resp_reg[3] <= resp[3];
                resp_reg[4] <= resp[4];

                sending <= 1'b1;
                resp_idx <= 3'd0;
                tx_start_o <= 1'b1;
                // drive first byte directly from combinational resp (valid
                // because combinational 'resp' was produced when state was
                // S_BUILD_RESPONSE)
                tx_data_8_o <= resp[3'd0];
            end else if (sending) begin
                // keep tx_start asserted while sending
                tx_start_o <= 1'b1;
                // advance on tx_done_sync
                if (tx_done_sync) begin
                    if (resp_idx < resp_len - 1) begin
                        resp_idx <= resp_idx + 1;
                        // use registered response for subsequent bytes
                        tx_data_8_o <= resp_reg[resp_idx + 1];
                    end else begin
                        // finished sending last byte
                        sending <= 1'b0;
                        tx_start_o <= 1'b0;
                        resp_idx <= 3'd0;
                        tx_data_8_o <= 8'd0;
                    end
                end
            end else begin
                tx_start_o <= 1'b0;
            end

            // state-driven side-effects
            // consume got_8 when entering checksum state
                if (state == S_GOT_8_BYTES && next_state == S_RECV_CHECKSUM) begin
                    got_8 <= 1'b0;
                    rx_cnt <= 3'd0;
                end

            // clear buffer on invalid checksum or header
                if (state == S_RECV_CHECKSUM && next_state == S_IDLE) begin
                    for (i=0;i<8;i++) rx_buf[i] <= 8'd0;
                rx_cnt <= 3'd0;
                got_8 <= 1'b0;
            end

            // if next state will be SEND_FIRST_BYTE -> start sending
            // use next_state (combinational) so we begin transmission on the
            // cycle we transition into the send state.
            if (next_state == S_SEND_FIRST_BYTE) begin
                sending <= 1'b1;
                resp_idx <= 3'd0;
            end

            // invalid header path cleanup
            if (state == S_GOT_8_BYTES && next_state == S_IDLE) begin
                for (i=0;i<8;i++) rx_buf[i] <= 8'd0;
                rx_cnt <= 3'd0;
                got_8 <= 1'b0;
            end
        end
    end

    // Combinational next_state and outputs, computations
    always @* begin
        // defaults
        next_state = state;
        hdr_in = {rx_buf[0], rx_buf[1]};
        num1 = {rx_buf[2], rx_buf[3]};
        num2 = {rx_buf[4], rx_buf[5]};
        opcode = rx_buf[6];
        // defaults for combinational signals to avoid latches
        result = 16'h0000;
        s4 = 8'h00;
        for (jj = 0; jj < 5; jj++) resp[jj] = 8'h00;

        // compute sum of all 8 bytes
        sum8 = 16'd0;
        for (i = 0; i < 8; i++) begin
            sum8 = sum8 + {8'd0, rx_buf[i]};
        end

        // default response length
        resp_len = 3'd5; // header(2) + result(2) + checksum(1)

        if (state == S_IDLE) begin
            if (got_8) begin
                next_state = S_GOT_8_BYTES;
            end else begin
                next_state = S_IDLE;
            end
        end else if (state == S_GOT_8_BYTES) begin
            if (hdr_in == 16'hBACD) begin
                next_state = S_RECV_CHECKSUM;
            end else begin
                next_state = S_IDLE;
            end
        end else if (state == S_RECV_CHECKSUM) begin
            if ((sum8 & 16'h00FF) == 16'h0000) begin
                next_state = S_BUILD_RESPONSE;
            end else begin
                next_state = S_IDLE;
            end
        end else if (state == S_BUILD_RESPONSE) begin
            if (opcode == 8'h00) begin
                result = num1 + num2;
            end else if (opcode == 8'h01) begin
                result = num1 - num2;
            end else begin
                result = 16'h0000;
            end

            resp[0] = 8'hAB;
            resp[1] = 8'hCD;
            resp[2] = result[15:8];
            resp[3] = result[7:0];
            s4 = (resp[0] + resp[1] + resp[2] + resp[3]) & 8'hFF;
            resp[4] = (8'h00 - s4);

            next_state = S_SEND_FIRST_BYTE;
        end else if (state == S_SEND_FIRST_BYTE) begin
            next_state = S_RESPONSE_READY;
        end else if (state == S_RESPONSE_READY) begin
            if (!sending) begin
                next_state = S_IDLE;
            end else begin
                next_state = S_RESPONSE_READY;
            end
        end else begin
            next_state = S_IDLE;
        end
    end

endmodule
