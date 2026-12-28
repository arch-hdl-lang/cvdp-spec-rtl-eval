module packet_controller (
  input logic clk,
  input logic rst,
  input logic rx_valid_i,
  input logic [7:0] rx_data_8_i,
  input logic tx_done_tick_i,
  output logic tx_start_o,
  output logic [7:0] tx_data_8_o
);

  typedef enum logic [2:0] {
    S_IDLE = 3'd0,
    S_GOT_8_BYTES = 3'd1,
    S_RECV_CHECKSUM = 3'd2,
    S_BUILD_RESPONSE = 3'd3,
    S_SEND_FIRST_BYTE = 3'd4,
    S_RESPONSE_READY = 3'd5
  } packet_controller_state_t;
  
  packet_controller_state_t state_r, state_next;
  
  logic [7:0] [7:0] buffer;
  logic [$clog2(9)-1:0] rx_count_r;
  logic [4:0] [7:0] resp_buf;
  logic [2:0] tx_index_r;
  logic tx_start_r;
  logic [7:0] tx_data_8_r;
  
  logic [15:0] in_header;
  logic [15:0] in_num1;
  logic [15:0] in_num2;
  logic [7:0] in_opcode;
  logic [15:0] sum16;
  logic [15:0] result_val;
  logic [7:0] sum4_8;
  logic [7:0] chk;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= S_IDLE;
      for (int __ri_buffer = 0; __ri_buffer < 8; __ri_buffer++) begin
        buffer[__ri_buffer] <= 0;
      end
      rx_count_r <= 0;
      for (int __ri_resp_buf = 0; __ri_resp_buf < 5; __ri_resp_buf++) begin
        resp_buf[__ri_resp_buf] <= 0;
      end
      tx_index_r <= 0;
      tx_start_r <= 1'b0;
      tx_data_8_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        S_IDLE: begin
          // Ports
          // Internal registers and wires
          // Receive buffer: 8 bytes
          // 0..8
          // Response buffer: 5 bytes (2-byte header, 2-byte result, 1-byte checksum)
          // 0..4
          // Output registers
          // Convenience wires: header, operands, opcode, incoming checksum
          // (no direct use of incoming checksum byte wire)
          // Combinational helpers: compute result and outgoing checksum bytes
          // Default combinational assignments visible in every state
          // assemble multi-byte fields (big-endian: buffer[0] is MSB of header)
          // compute sum of all 8 received bytes into a 16-bit accumulator
          // Expose outputs
          // compute result (combinational) per opcode
          // checksum over header + result bytes
          // FSM states and reset (uses module clock)
          // Accept incoming bytes when rx_valid_i asserted (store up to 8)
          if (rx_valid_i) begin
            if (rx_count_r < 8) begin
              buffer[rx_count_r] <= rx_data_8_i;
              rx_count_r <= rx_count_r + 1;
            end
          end
          // ensure outputs idle
          tx_start_r <= 1'b0;
        end
        S_GOT_8_BYTES: begin
          // transition to got-8 once we've sampled 8 bytes
          // If header invalid, clear and prepare to return to IDLE
          if (in_header != 16'd47821) begin
            rx_count_r <= 0;
            for (int i = 0; i <= 7; i++) begin
              buffer[i] <= 0;
            end
          end
        end
        S_RECV_CHECKSUM: begin
          // transitions: either proceed to checksum or back to idle on bad header
          // On checksum failure, clear buffer and count
          if (sum16[7:0] != 0) begin
            rx_count_r <= 0;
            for (int i = 0; i <= 7; i++) begin
              buffer[i] <= 0;
            end
          end
        end
        S_BUILD_RESPONSE: begin
          // Build response bytes (big-endian)
          resp_buf[0] <= 8'd171;
          // header high
          resp_buf[1] <= 8'd205;
          // header low
          resp_buf[2] <= result_val[15:8];
          resp_buf[3] <= result_val[7:0];
          // Compute checksum byte so that sum(resp_buf[0..4]) % 256 == 0
          resp_buf[4] <= chk;
          // prepare to send
          tx_index_r <= 0;
          tx_data_8_r <= 8'd171;
          tx_start_r <= 1'b1;
        end
        S_SEND_FIRST_BYTE: begin
          // On tx_done_tick_i advance the transmit index or finish
          if (tx_done_tick_i) begin
            if (tx_index_r < 4) begin
              tx_index_r <= tx_index_r + 1;
              tx_data_8_r <= resp_buf[tx_index_r + 1];
            end else begin
              // finalize and clear
              tx_start_r <= 1'b0;
              rx_count_r <= 0;
            end
          end
        end
        S_RESPONSE_READY: begin
          if (tx_done_tick_i) begin
            if (tx_index_r < 4) begin
              tx_index_r <= tx_index_r + 1;
              tx_data_8_r <= resp_buf[tx_index_r + 1];
            end else begin
              tx_start_r <= 1'b0;
              rx_count_r <= 0;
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
      S_IDLE: begin
        if (rx_count_r == 8) state_next = S_GOT_8_BYTES;
      end
      S_GOT_8_BYTES: begin
        if (in_header == 16'd47821) state_next = S_RECV_CHECKSUM;
        else if (in_header != 16'd47821) state_next = S_IDLE;
      end
      S_RECV_CHECKSUM: begin
        if (sum16[7:0] == 0) state_next = S_BUILD_RESPONSE;
        else if (sum16[7:0] != 0) state_next = S_IDLE;
      end
      S_BUILD_RESPONSE: begin
        state_next = S_SEND_FIRST_BYTE;
      end
      S_SEND_FIRST_BYTE: begin
        if (tx_done_tick_i && tx_index_r < 4) state_next = S_RESPONSE_READY;
        else if (tx_done_tick_i && tx_index_r >= 4) state_next = S_IDLE;
      end
      S_RESPONSE_READY: begin
        if (!(tx_done_tick_i && tx_index_r >= 4)) state_next = S_RESPONSE_READY;
        else if (tx_done_tick_i && tx_index_r >= 4) state_next = S_IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    in_header = {buffer[0], buffer[1]};
    in_num1 = {buffer[2], buffer[3]};
    in_num2 = {buffer[4], buffer[5]};
    in_opcode = buffer[6];
    sum16 = 0;
    for (int i = 0; i <= 7; i++) begin
      sum16 = sum16 + 16'($unsigned(buffer[i]));
    end
    tx_start_o = tx_start_r;
    tx_data_8_o = tx_data_8_r;
    unique case (in_opcode)
      8'd0: begin
        result_val = ($bits(in_num1) > $bits(in_num2) ? $bits(in_num1) : $bits(in_num2))'(in_num1 + in_num2);
      end
      8'd1: begin
        result_val = ($bits(in_num1) > $bits(in_num2) ? $bits(in_num1) : $bits(in_num2))'(in_num1 - in_num2);
      end
      default: begin
        result_val = 0;
      end
    endcase
    sum4_8 = ((8 > $bits(result_val[15:8]) ? 8 : $bits(result_val[15:8])) > $bits(result_val[7:0]) ? (8 > $bits(result_val[15:8]) ? 8 : $bits(result_val[15:8])) : $bits(result_val[7:0]))'(((8 > $bits(result_val[15:8]) ? 8 : $bits(result_val[15:8]))'((8'(8'd171 + 8'd205)) + result_val[15:8])) + result_val[7:0]);
    chk = (1 > $bits(sum4_8) ? 1 : $bits(sum4_8))'(0 - sum4_8);
    unique case (state_r)
      S_IDLE: begin
      end
      S_GOT_8_BYTES: begin
      end
      S_RECV_CHECKSUM: begin
      end
      S_BUILD_RESPONSE: begin
      end
      S_SEND_FIRST_BYTE: begin
      end
      S_RESPONSE_READY: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) !rst |-> state_r < 6)
    else $fatal(1, "FSM ILLEGAL STATE: packet_controller.state_r = %0d", state_r);
  _auto_reach_S_IDLE: cover property (@(posedge clk) state_r == S_IDLE);
  _auto_reach_S_GOT_8_BYTES: cover property (@(posedge clk) state_r == S_GOT_8_BYTES);
  _auto_reach_S_RECV_CHECKSUM: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM);
  _auto_reach_S_BUILD_RESPONSE: cover property (@(posedge clk) state_r == S_BUILD_RESPONSE);
  _auto_reach_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE);
  _auto_reach_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_RESPONSE_READY);
  _auto_tr_S_IDLE_to_S_GOT_8_BYTES: cover property (@(posedge clk) state_r == S_IDLE && state_next == S_GOT_8_BYTES);
  _auto_tr_S_GOT_8_BYTES_to_S_RECV_CHECKSUM: cover property (@(posedge clk) state_r == S_GOT_8_BYTES && state_next == S_RECV_CHECKSUM);
  _auto_tr_S_GOT_8_BYTES_to_S_IDLE: cover property (@(posedge clk) state_r == S_GOT_8_BYTES && state_next == S_IDLE);
  _auto_tr_S_RECV_CHECKSUM_to_S_BUILD_RESPONSE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_BUILD_RESPONSE);
  _auto_tr_S_RECV_CHECKSUM_to_S_IDLE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_IDLE);
  _auto_tr_S_BUILD_RESPONSE_to_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_BUILD_RESPONSE && state_next == S_SEND_FIRST_BYTE);
  _auto_tr_S_SEND_FIRST_BYTE_to_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE && state_next == S_RESPONSE_READY);
  _auto_tr_S_SEND_FIRST_BYTE_to_S_IDLE: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE && state_next == S_IDLE);
  _auto_tr_S_RESPONSE_READY_to_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_RESPONSE_READY);
  _auto_tr_S_RESPONSE_READY_to_S_IDLE: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_IDLE);
  // synopsys translate_on

endmodule

// stay in this state until we've seen the final tx_done_tick_i that brings us to index >= 4
