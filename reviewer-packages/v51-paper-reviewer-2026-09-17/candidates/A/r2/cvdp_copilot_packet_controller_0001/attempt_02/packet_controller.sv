//! ---
//! spec_md: doc/specs/packet_controller.md
//! tags: [packet_controller, fsm, checksum, serial]
//! refs:
//!   - "Spec: cvdp_copilot_packet_controller_0001"
//! ---
//!
//! Packet controller: receives 8-byte request packets (header 0xBACD), validates
//! a zero-sum (mod 256) checksum, computes a 16-bit result (add/sub) and emits a
//! 5-byte response (header 0xABCD, result[15:0], checksum) when valid.
/// Top-level packet controller FSM.
/// Receives RX byte strobe, accumulates 8-byte requests, validates header and
/// checksum, computes result, and transmits a 5-byte response synchronized to
/// tx_done_tick_i.
module packet_controller #(
  localparam int RX_LEN = 8,
  localparam int RESP_LEN = 5,
  localparam int COUNT_W = $clog2(RX_LEN),
  localparam int RESP_COUNT_W = $clog2(RESP_LEN)
) (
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
    S_PREP_RESPONSE = 3'd4,
    S_SEND_FIRST_BYTE = 3'd5,
    S_RESPONSE_READY = 3'd6
  } packet_controller_state_t;
  
  packet_controller_state_t state_r, state_next;
  
  logic [RX_LEN-1:0] [7:0] rx_buf;
  logic [COUNT_W-1:0] rx_count;
  logic [11:0] sum_r;
  logic [RESP_LEN-1:0] [7:0] resp_bytes;
  logic [RESP_COUNT_W-1:0] resp_index;
  logic transmitting;
  logic [15:0] result_r;
  
  logic [COUNT_W-1:0] RX_LAST;
  assign RX_LAST = 7;
  logic [RESP_COUNT_W-1:0] RESP_LAST;
  assign RESP_LAST = 4;
  logic header_ok;
  assign header_ok = {rx_buf[0], rx_buf[1]} == 16'd47821;
  logic checksum_ok;
  assign checksum_ok = sum_r[7:0] == 0;
  logic [15:0] num1;
  assign num1 = {rx_buf[2], rx_buf[3]};
  logic [15:0] num2;
  assign num2 = {rx_buf[4], rx_buf[5]};
  logic [7:0] resp0;
  assign resp0 = 8'd171;
  logic [7:0] resp1;
  assign resp1 = 8'd205;
  logic [15:0] resp_sum_wide;
  assign resp_sum_wide = 16'((16'((16'(16'($unsigned(resp0)) + 16'($unsigned(resp1)))) + 16'($unsigned(result_r[15:8])))) + 16'($unsigned(result_r[7:0])));
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= S_IDLE;
      for (int __ri_rx_buf = 0; __ri_rx_buf < RX_LEN; __ri_rx_buf++) begin
        rx_buf[__ri_rx_buf] <= 0;
      end
      rx_count <= 0;
      sum_r <= 0;
      for (int __ri_resp_bytes = 0; __ri_resp_bytes < RESP_LEN; __ri_resp_bytes++) begin
        resp_bytes[__ri_resp_bytes] <= 0;
      end
      resp_index <= 0;
      transmitting <= 1'b0;
      result_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        S_IDLE: begin
          // operands as combinational lets (can read regs)
          // response header constants
          // checksum helper computed from registered result_r when needed
          if (rx_valid_i) begin
            rx_buf[rx_count] <= rx_data_8_i;
            sum_r <= 12'(sum_r + 12'($unsigned(rx_data_8_i)));
            rx_count <= (COUNT_W > 1 ? COUNT_W : 1)'(rx_count + 1);
          end
        end
        S_RECV_CHECKSUM: begin
          if (!(header_ok && checksum_ok)) begin
            sum_r <= 0;
            rx_count <= 0;
          end
        end
        S_BUILD_RESPONSE: begin
          if (rx_buf[6] == 8'd0) begin
            result_r <= ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 + num2);
          end else if (rx_buf[6] == 8'd1) begin
            result_r <= ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 - num2);
          end else begin
            result_r <= 0;
          end
        end
        S_PREP_RESPONSE: begin
          resp_bytes[0] <= resp0;
          resp_bytes[1] <= resp1;
          resp_bytes[2] <= result_r[15:8];
          resp_bytes[3] <= result_r[7:0];
          resp_bytes[4] <= (1 > $bits(resp_sum_wide[7:0]) ? 1 : $bits(resp_sum_wide[7:0]))'(0 - resp_sum_wide[7:0]);
          resp_index <= 0;
          transmitting <= 1'b1;
        end
        S_SEND_FIRST_BYTE: begin
          if (tx_done_tick_i) begin
            resp_index <= (RESP_COUNT_W > 1 ? RESP_COUNT_W : 1)'(resp_index + 1);
          end
        end
        S_RESPONSE_READY: begin
          if (tx_done_tick_i) begin
            if (resp_index == RESP_LAST) begin
              transmitting <= 1'b0;
              resp_index <= 0;
              sum_r <= 0;
              rx_count <= 0;
            end else begin
              resp_index <= (RESP_COUNT_W > 1 ? RESP_COUNT_W : 1)'(resp_index + 1);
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
        if (rx_count == RX_LAST && rx_valid_i) state_next = S_GOT_8_BYTES;
      end
      S_GOT_8_BYTES: begin
        state_next = S_RECV_CHECKSUM;
      end
      S_RECV_CHECKSUM: begin
        if (header_ok && checksum_ok) state_next = S_BUILD_RESPONSE;
        else if (!(header_ok && checksum_ok)) state_next = S_IDLE;
      end
      S_BUILD_RESPONSE: begin
        state_next = S_PREP_RESPONSE;
      end
      S_PREP_RESPONSE: begin
        state_next = S_SEND_FIRST_BYTE;
      end
      S_SEND_FIRST_BYTE: begin
        if (tx_done_tick_i) state_next = S_RESPONSE_READY;
      end
      S_RESPONSE_READY: begin
        if (tx_done_tick_i && resp_index == RESP_LAST) state_next = S_IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    tx_start_o = 1'b0;
    tx_data_8_o = 0;
    unique case (state_r)
      S_IDLE: begin
        tx_start_o = 1'b0;
      end
      S_GOT_8_BYTES: begin
      end
      S_RECV_CHECKSUM: begin
        tx_start_o = 1'b0;
      end
      S_BUILD_RESPONSE: begin
        tx_start_o = 1'b0;
      end
      S_PREP_RESPONSE: begin
        tx_start_o = 1'b0;
      end
      S_SEND_FIRST_BYTE: begin
        tx_start_o = 1'b1;
        tx_data_8_o = resp_bytes[resp_index];
      end
      S_RESPONSE_READY: begin
        tx_start_o = 1'b1;
        tx_data_8_o = resp_bytes[resp_index];
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) !rst |-> state_r < 7)
    else $fatal(1, "FSM ILLEGAL STATE: packet_controller.state_r = %0d", state_r);
  _auto_reach_S_IDLE: cover property (@(posedge clk) state_r == S_IDLE);
  _auto_reach_S_GOT_8_BYTES: cover property (@(posedge clk) state_r == S_GOT_8_BYTES);
  _auto_reach_S_RECV_CHECKSUM: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM);
  _auto_reach_S_BUILD_RESPONSE: cover property (@(posedge clk) state_r == S_BUILD_RESPONSE);
  _auto_reach_S_PREP_RESPONSE: cover property (@(posedge clk) state_r == S_PREP_RESPONSE);
  _auto_reach_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE);
  _auto_reach_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_RESPONSE_READY);
  _auto_tr_S_IDLE_to_S_GOT_8_BYTES: cover property (@(posedge clk) state_r == S_IDLE && state_next == S_GOT_8_BYTES);
  _auto_tr_S_GOT_8_BYTES_to_S_RECV_CHECKSUM: cover property (@(posedge clk) state_r == S_GOT_8_BYTES && state_next == S_RECV_CHECKSUM);
  _auto_tr_S_RECV_CHECKSUM_to_S_BUILD_RESPONSE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_BUILD_RESPONSE);
  _auto_tr_S_RECV_CHECKSUM_to_S_IDLE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_IDLE);
  _auto_tr_S_BUILD_RESPONSE_to_S_PREP_RESPONSE: cover property (@(posedge clk) state_r == S_BUILD_RESPONSE && state_next == S_PREP_RESPONSE);
  _auto_tr_S_PREP_RESPONSE_to_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_PREP_RESPONSE && state_next == S_SEND_FIRST_BYTE);
  _auto_tr_S_SEND_FIRST_BYTE_to_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE && state_next == S_RESPONSE_READY);
  _auto_tr_S_RESPONSE_READY_to_S_IDLE: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_IDLE);
  // synopsys translate_on

endmodule

