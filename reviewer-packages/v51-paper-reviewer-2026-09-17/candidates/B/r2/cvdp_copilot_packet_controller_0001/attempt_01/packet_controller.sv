module packet_controller (
  input  logic        clk,
  input  logic        rst,
  input  logic        rx_valid_i,
  input  logic [7:0]  rx_data_8_i,
  input  logic        tx_done_tick_i,

  output logic        tx_start_o,
  output logic [7:0]  tx_data_8_o
);

  // FSM state encoding (use localparams for compatibility)
  localparam logic [2:0] S_IDLE = 3'd0;
  localparam logic [2:0] S_GOT_8_BYTES = 3'd1;
  localparam logic [2:0] S_RECV_CHECKSUM = 3'd2;
  localparam logic [2:0] S_BUILD_RESPONSE = 3'd3;
  localparam logic [2:0] S_SEND_FIRST_BYTE = 3'd4;
  localparam logic [2:0] S_RESPONSE_READY = 3'd5;

  logic [2:0] state_r, state_n;

  // receive buffer and count (individual regs to avoid unpacked array syntax issues)
  logic [7:0] buf0, buf1, buf2, buf3, buf4, buf5, buf6, buf7;
  logic [2:0] rx_count_r, rx_count_n;

  // parsed fields
  logic [15:0] header_r;
  logic [15:0] num1_r;
  logic [15:0] num2_r;
  logic [7:0]  opcode_r;

  // computed values
  logic [7:0]  recv_sum;
  logic        checksum_ok;

  // response building (individual regs for bytes)
  logic [7:0] resp0, resp1, resp2, resp3, resp4; // 5 bytes: header(2) result(2) checksum(1)
  logic [2:0] resp_idx_r, resp_idx_n;
  logic [15:0] result_r;

  // tx control
  logic tx_start_r;
  logic [7:0] tx_data_r;

  // combinational: compute recv_sum when 8 bytes present
  // sum8 used for checksum computation
  logic [7:0] sum8;
  always_comb begin
    recv_sum = 8'h0;
    recv_sum = recv_sum + buf0;
    recv_sum = recv_sum + buf1;
    recv_sum = recv_sum + buf2;
    recv_sum = recv_sum + buf3;
    recv_sum = recv_sum + buf4;
    recv_sum = recv_sum + buf5;
    recv_sum = recv_sum + buf6;
    recv_sum = recv_sum + buf7;
    checksum_ok = (recv_sum == 8'h00);
  end

  // combinational next-state and outputs
  always_comb begin
    // defaults
    state_n = state_r;
    rx_count_n = rx_count_r;
    resp_idx_n = resp_idx_r;
    tx_start_r = 1'b0;
    tx_data_r = tx_data_8_o; // preserve by default

    case (state_r)
      S_IDLE: begin
        if (rx_valid_i) begin
          // capture first byte into buffer[0]
          rx_count_n = rx_count_r + 3'd1;
          state_n = (rx_count_r == 3'd7) ? S_GOT_8_BYTES : S_IDLE;
        end
      end

      S_GOT_8_BYTES: begin
        // parse header and prepare to validate checksum
        state_n = S_RECV_CHECKSUM;
      end

      S_RECV_CHECKSUM: begin
        if (checksum_ok && header_r == 16'hBACD) begin
          state_n = S_BUILD_RESPONSE;
        end else begin
          state_n = S_IDLE;
        end
      end

      S_BUILD_RESPONSE: begin
        // compute result based on opcode
        state_n = S_SEND_FIRST_BYTE;
      end

      S_SEND_FIRST_BYTE: begin
        // start sending first byte
        tx_start_r = 1'b1;
        tx_data_r = resp0;
        if (tx_done_tick_i) begin
          resp_idx_n = 3'd1;
          state_n = S_RESPONSE_READY;
        end
      end

      S_RESPONSE_READY: begin
        tx_start_r = 1'b1;
        case (resp_idx_r)
          3'd0: tx_data_r = resp0;
          3'd1: tx_data_r = resp1;
          3'd2: tx_data_r = resp2;
          3'd3: tx_data_r = resp3;
          default: tx_data_r = resp4;
        endcase
        if (tx_done_tick_i) begin
          if (resp_idx_r == 3'd4) begin
            // finished sending all 5 bytes
            state_n = S_IDLE;
            resp_idx_n = 3'd0;
          end else begin
            resp_idx_n = resp_idx_r + 3'd1;
            state_n = S_RESPONSE_READY;
          end
        end
      end

      default: state_n = S_IDLE;
    endcase
  end

  // sequential: registers, buffer capture, parsing, response build
  always_ff @(posedge clk or posedge rst) begin
      if (rst) begin
      state_r <= S_IDLE;
      rx_count_r <= 3'd0;
      resp_idx_r <= 3'd0;
      tx_start_o <= 1'b0;
      tx_data_8_o <= 8'h00;
      // clear buffer
      buf0 <= 8'h00; buf1 <= 8'h00; buf2 <= 8'h00; buf3 <= 8'h00;
      buf4 <= 8'h00; buf5 <= 8'h00; buf6 <= 8'h00; buf7 <= 8'h00;
    end else begin
      state_r <= state_n;
      rx_count_r <= rx_count_n;
      resp_idx_r <= resp_idx_n;

      // capture incoming bytes when rx_valid_i
      if (rx_valid_i) begin
        // write incoming byte at position rx_count_r
        unique case (rx_count_r)
          3'd0: buf0 <= rx_data_8_i;
          3'd1: buf1 <= rx_data_8_i;
          3'd2: buf2 <= rx_data_8_i;
          3'd3: buf3 <= rx_data_8_i;
          3'd4: buf4 <= rx_data_8_i;
          3'd5: buf5 <= rx_data_8_i;
          3'd6: buf6 <= rx_data_8_i;
          3'd7: buf7 <= rx_data_8_i;
          default: begin end
        endcase
      end

      // on entering S_GOT_8_BYTES, latch parsed fields
      if (state_n == S_RECV_CHECKSUM && state_r == S_GOT_8_BYTES) begin
        header_r <= {buf0, buf1};
        num1_r   <= {buf2, buf3};
        num2_r   <= {buf4, buf5};
        opcode_r <= buf6;
      end

      // build response when entering S_BUILD_RESPONSE
      if (state_n == S_SEND_FIRST_BYTE && state_r == S_BUILD_RESPONSE) begin
        // compute result
        case (opcode_r)
          8'h00: result_r <= num1_r + num2_r;
          8'h01: result_r <= num1_r - num2_r;
          default: result_r <= 16'h0000;
        endcase

        // prepare response bytes
        resp0 <= 8'hAB; // header high byte for 16'hABCD
        resp1 <= 8'hCD; // header low byte
        resp2 <= result_r[15:8];
        resp3 <= result_r[7:0];
        // compute checksum so sum of all response bytes == 0
        // sum = resp0 + resp1 + resp2 + resp3 + checksum == 0 => checksum = - (sum of first 4)
        sum8 <= resp0 + resp1 + resp2 + resp3;
        resp4 <= (~sum8) + 8'h01; // two's complement (negate) of lower byte

        // initialize tx outputs for first byte (will be asserted in combinational)
      end

      // drive tx outputs registers
      tx_start_o <= tx_start_r;
      tx_data_8_o <= tx_data_r;

      // when returning to idle, clear rx_count to accept new packet
      if (state_n == S_IDLE) begin
        rx_count_r <= 3'd0;
      end

    end
  end

endmodule
