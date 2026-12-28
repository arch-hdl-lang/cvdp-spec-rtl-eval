module packet_controller(
    input  logic        clk,
    input  logic        rst,
    input  logic        rx_valid_i,
    input  logic [7:0]  rx_data_8_i,
    input  logic        tx_done_tick_i,

    output logic        tx_start_o,
    output logic [7:0]  tx_data_8_o
);

    // FSM states
    typedef enum logic [2:0] {
        S_IDLE = 3'd0,
        S_GOT_8_BYTES = 3'd1,
        S_RECV_CHECKSUM = 3'd2,
        S_BUILD_RESPONSE = 3'd3,
        S_SEND_FIRST_BYTE = 3'd4,
        S_RESPONSE_READY = 3'd5
    } state_t;

    state_t state_r, state_n;

    // Receive buffer
    logic [7:0] rx_buf [0:7];
    logic [3:0] rx_count_r;

    // Sum for checksum (mod 256)
    logic [7:0] sum_bytes_r;

    // Parsed fields
    logic [15:0] header_r;
    logic [15:0] num1_r, num2_r;
    logic [7:0] opcode_r;
    // rx_checksum byte not stored separately (sum check uses all bytes)

    // Response packet
    logic [7:0] resp_buf [0:4]; // 5 bytes: hdr[15:8], hdr[7:0], res[15:8], res[7:0], checksum
    logic [2:0] resp_len = 3'd5;
    logic [2:0] resp_idx_r, resp_idx_n;

    logic [7:0] resp_buf_next [0:4];
    logic [15:0] result_r;
    logic [15:0] result_val;

    // tx control
    logic tx_active_r, tx_active_n;
    logic tx_done_sync_r, tx_done_sync_rr;

    // tmp variable for checksum computation (mod 256)
    logic [7:0] tmp_sum;

    // Synchronize tx_done_tick_i to clock domain (assuming single clk domain but tick is async)
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            tx_done_sync_r <= 1'b0;
            tx_done_sync_rr <= 1'b0;
        end else begin
            tx_done_sync_r <= tx_done_tick_i;
            tx_done_sync_rr <= tx_done_sync_r;
        end
    end
    wire tx_done_pulse = tx_done_sync_r & ~tx_done_sync_rr;

    // Default next-state assignments
    always_comb begin
        state_n = state_r;
        resp_idx_n = resp_idx_r;
        tx_active_n = tx_active_r;
        // default next resp buffer equals current
        for (int ii=0; ii<5; ii++) resp_buf_next[ii] = resp_buf[ii];
        result_val = result_r;
        case (state_r)
            S_IDLE: begin
                // wait for 8 bytes to accumulate
                if (rx_count_r == 4'd8) begin
                    state_n = S_GOT_8_BYTES;
                end
            end

            S_GOT_8_BYTES: begin
                // parse header and compute checksum already available
                // check header
                if (header_r == 16'hBACD) begin
                    state_n = S_RECV_CHECKSUM;
                end else begin
                    // invalid header -> reset
                    state_n = S_IDLE;
                end
            end

            S_RECV_CHECKSUM: begin
                // validate checksum: sum of all 8 bytes modulo 256 == 0
                if ((sum_bytes_r[7:0]) == 8'h00) begin
                    state_n = S_BUILD_RESPONSE;
                end else begin
                    state_n = S_IDLE;
                end
            end

            S_BUILD_RESPONSE: begin
                // build response buffer and compute its checksum
                // compute result combinationally
                unique case (opcode_r)
                    8'h00: result_val = num1_r + num2_r;
                    8'h01: result_val = num1_r - num2_r;
                    default: result_val = 16'h0000;
                endcase

                // construct response bytes
                resp_buf_next[0] = 8'hAB; // header high
                resp_buf_next[1] = 8'hCD; // header low
                resp_buf_next[2] = result_val[15:8];
                resp_buf_next[3] = result_val[7:0];
                tmp_sum = resp_buf_next[0] + resp_buf_next[1] + resp_buf_next[2] + resp_buf_next[3];
                resp_buf_next[4] = (8'h00 - tmp_sum);

                state_n = S_SEND_FIRST_BYTE;
            end

            S_SEND_FIRST_BYTE: begin
                // start transmission of first byte
                tx_active_n = 1'b1;
                if (tx_done_pulse) begin
                    // advance
                    resp_idx_n = 3'd1;
                    state_n = S_RESPONSE_READY;
                end
            end

            S_RESPONSE_READY: begin
                tx_active_n = 1'b1;
                if (tx_done_pulse) begin
                    if (resp_idx_r == (resp_len - 1)) begin
                        // finished
                        resp_idx_n = 3'd0;
                        tx_active_n = 1'b0;
                        state_n = S_IDLE;
                    end else begin
                        resp_idx_n = resp_idx_r + 3'd1;
                    end
                end
            end

            default: state_n = S_IDLE;
        endcase
    end

    // Sequential logic: update counters, buffer capture, parsing, response build, outputs
    integer i;
    always_ff @(posedge clk or posedge rst) begin
            if (rst) begin
            state_r <= S_IDLE;
            rx_count_r <= 4'd0;
            sum_bytes_r <= 8'd0;
            for (i=0;i<8;i=i+1) rx_buf[i] <= 8'h00;
            header_r <= 16'h0000;
            num1_r <= 16'h0000;
            num2_r <= 16'h0000;
            opcode_r <= 8'h00;
            resp_idx_r <= 3'd0;
            resp_buf[0] <= 8'h00; resp_buf[1] <= 8'h00; resp_buf[2] <= 8'h00; resp_buf[3] <= 8'h00; resp_buf[4] <= 8'h00;
            result_r <= 16'h0000;
            tx_active_r <= 1'b0;
            tx_data_8_o <= 8'h00;
            tx_start_o <= 1'b0;
        end else begin
            state_r <= state_n;
            tx_active_r <= tx_active_n;

            // Capture incoming bytes when rx_valid_i asserted and we have space
            if (rx_valid_i) begin
                if (rx_count_r < 4'd8) begin
                    rx_buf[rx_count_r[2:0]] <= rx_data_8_i;
                    rx_count_r <= rx_count_r + 4'd1;
                    sum_bytes_r <= sum_bytes_r + rx_data_8_i; // wraps mod 256
                end
            end

            // When we transition to S_GOT_8_BYTES, parse fields
            if (state_r == S_IDLE && state_n == S_GOT_8_BYTES) begin
                // parse rx_buf into fields
                header_r <= {rx_buf[0], rx_buf[1]};
                num1_r <= {rx_buf[2], rx_buf[3]};
                num2_r <= {rx_buf[4], rx_buf[5]};
                opcode_r <= rx_buf[6];
            end

            // If we return to idle due to error or finishing, clear counters and sum
            if ((state_n == S_IDLE) && (state_r != S_IDLE)) begin
                rx_count_r <= 4'd0;
                sum_bytes_r <= 8'd0;
                // clear buffer
                for (i=0;i<8;i=i+1) rx_buf[i] <= 8'h00;
            end

    // Build response when entering S_BUILD_RESPONSE
            // when entering BUILD_RESPONSE commit combinationally computed response
            if (state_r == S_RECV_CHECKSUM && state_n == S_BUILD_RESPONSE) begin
                // copy precomputed resp_buf_next to resp_buf registers
                for (i=0;i<5;i=i+1) resp_buf[i] <= resp_buf_next[i];
                result_r <= result_val;
                resp_idx_r <= 3'd0;
            end

            // Drive outputs based on current sending state and index
            case (state_r)
                S_SEND_FIRST_BYTE: begin
                    tx_start_o <= 1'b1;
                    tx_data_8_o <= resp_buf[0];
                end
                S_RESPONSE_READY: begin
                    tx_start_o <= 1'b1;
                    tx_data_8_o <= resp_buf[resp_idx_r];
                end
                default: begin
                    tx_start_o <= 1'b0;
                    tx_data_8_o <= 8'h00;
                end
            endcase

            // Commit next-state values for resp_idx and tx_active
            resp_idx_r <= resp_idx_n;
            tx_active_r <= tx_active_n;
        end
    end

endmodule
