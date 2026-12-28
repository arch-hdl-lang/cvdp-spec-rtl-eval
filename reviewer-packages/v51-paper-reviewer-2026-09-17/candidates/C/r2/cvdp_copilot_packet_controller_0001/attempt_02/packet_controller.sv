/// Packet controller FSM: receives 8-byte packets, validates header/checksum,
/// computes response (header 0xABCD + 16-bit result + checksum) and transmits 5-byte response.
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
  
  logic [3:0] rx_count;
  logic [7:0] [7:0] buffer;
  logic rx_reset_flag;
  logic [4:0] [7:0] resp_buf;
  logic [2:0] tx_index;
  logic tx_active;
  logic [7:0] tx_data_reg;
  
  logic [15:0] hdr16;
  assign hdr16 = {buffer[0], buffer[1]};
  logic [15:0] num1;
  assign num1 = {buffer[2], buffer[3]};
  logic [15:0] num2;
  assign num2 = {buffer[4], buffer[5]};
  logic [7:0] opcode;
  assign opcode = buffer[6];
  logic [7:0] recv_sum8;
  assign recv_sum8 = 8'((8'((8'((8'((8'((8'((8'(buffer[0] + buffer[1])) + buffer[2])) + buffer[3])) + buffer[4])) + buffer[5])) + buffer[6])) + buffer[7]);
  logic [15:0] add_res;
  assign add_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 + num2);
  logic [15:0] sub_res;
  assign sub_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 - num2);
  logic [15:0] result16;
  assign result16 = opcode == 8'd0 ? add_res : opcode == 8'd1 ? sub_res : 16'd0;
  logic [7:0] resp_sum8;
  assign resp_sum8 = ((8 > $bits(result16[15:8]) ? 8 : $bits(result16[15:8])) > $bits(result16[7:0]) ? (8 > $bits(result16[15:8]) ? 8 : $bits(result16[15:8])) : $bits(result16[7:0]))'(((8 > $bits(result16[15:8]) ? 8 : $bits(result16[15:8]))'((8'(8'd171 + 8'd205)) + result16[15:8])) + result16[7:0]);
  logic [7:0] resp_checksum;
  assign resp_checksum = (8 > $bits(resp_sum8) ? 8 : $bits(resp_sum8))'(8'(0) - resp_sum8);
  assign tx_start_o = tx_active;
  assign tx_data_8_o = tx_data_reg;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= S_IDLE;
      rx_count <= 0;
      for (int __ri_buffer = 0; __ri_buffer < 8; __ri_buffer++) begin
        buffer[__ri_buffer] <= 0;
      end
      rx_reset_flag <= 0;
      for (int __ri_resp_buf = 0; __ri_resp_buf < 5; __ri_resp_buf++) begin
        resp_buf[__ri_resp_buf] <= 0;
      end
      tx_index <= 0;
      tx_active <= 0;
      tx_data_reg <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        S_IDLE: begin
          /// Parameters: none
          // registers and storage
          // receive buffer for 8 bytes
          // response buffer (5 bytes)
          // 0..4
          // default clock for sequential blocks
          // derived combinational helpers
          // wrapping sum of 8 bytes (mod 256)
          // FSM states
          // result computation helpers
          // response checksum computed from header and result bytes
          // FSM states
          // accept incoming bytes until 8 collected; also clear after error via rx_reset_flag
          if (rx_reset_flag) begin
            rx_count <= 0;
            rx_reset_flag <= 1'b0;
          end else if (rx_valid_i) begin
            buffer[rx_count] <= rx_data_8_i;
            rx_count <= rx_count + 1;
          end
        end
        S_GOT_8_BYTES: begin
          // transition to GOT_8_BYTES when the 8th byte is stored (rx_count was 7 before increment)
          // verify header first; if header bad go back to idle and clear buffer
          // nothing to assign here; helpers above compute hdr and checksum
          // header check
          // set reset flag on bad header
          if (hdr16 != 16'd47821) begin
            rx_reset_flag <= 1'b1;
          end
        end
        S_RECV_CHECKSUM: begin
          // validate sum == 0 (mod 256)
          // nothing to drive here; decision made below
          if (recv_sum8 != 8'd0) begin
            rx_reset_flag <= 1'b1;
          end
        end
        S_BUILD_RESPONSE: begin
          // compute result and build 5-byte response: header 0xABCD, result[15:8], result[7:0], checksum
          // header bytes
          resp_buf[0] <= 8'd171;
          // header high
          resp_buf[1] <= 8'd205;
          // header low
          resp_buf[2] <= result16[15:8];
          resp_buf[3] <= result16[7:0];
          // assign precomputed checksum
          resp_buf[4] <= resp_checksum;
          // prepare tx state
          tx_index <= 0;
          // ensure start pulse is low until we explicitly drive it when sending
          tx_active <= 1'b0;
        end
        S_SEND_FIRST_BYTE: begin
          // present the current byte and pulse tx_start for one cycle
          tx_data_reg <= resp_buf[tx_index];
          tx_active <= 1'b1;
        end
        S_RESPONSE_READY: begin
          // immediately move to the ready/wait state; the start pulse lasts one cycle
          // clear the one-cycle start pulse
          tx_active <= 1'b0;
          // when the transmitter signals the byte is done, either finish or
          // prepare the next byte by incrementing tx_index; the next state's
          // SEND_FIRST_BYTE will present the next byte and pulse tx_start.
          if (tx_done_tick_i) begin
            if (tx_index == 4) begin
              // last byte was transmitted; finish
              tx_index <= 0;
              rx_reset_flag <= 1'b1;
            end else begin
              // clear receive buffer for next packet
              tx_index <= tx_index + 1;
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
        if (rx_valid_i && rx_count == 7) state_next = S_GOT_8_BYTES;
      end
      S_GOT_8_BYTES: begin
        if (hdr16 == 16'd47821) state_next = S_RECV_CHECKSUM;
        else if (hdr16 != 16'd47821 && 1'b1) state_next = S_IDLE;
      end
      S_RECV_CHECKSUM: begin
        if (recv_sum8 == 8'd0) state_next = S_BUILD_RESPONSE;
        else if (recv_sum8 != 8'd0 && 1'b1) state_next = S_IDLE;
      end
      S_BUILD_RESPONSE: begin
        state_next = S_SEND_FIRST_BYTE;
      end
      S_SEND_FIRST_BYTE: begin
        state_next = S_RESPONSE_READY;
      end
      S_RESPONSE_READY: begin
        if (rx_reset_flag && 1'b1) state_next = S_IDLE;
        else if (tx_done_tick_i && tx_index != 4) state_next = S_SEND_FIRST_BYTE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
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
  _auto_tr_S_RESPONSE_READY_to_S_IDLE: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_IDLE);
  _auto_tr_S_RESPONSE_READY_to_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_SEND_FIRST_BYTE);
  // synopsys translate_on

endmodule

// if last byte just finished, return to idle
// if transmitter finished a byte and more remain, send next
// outputs
