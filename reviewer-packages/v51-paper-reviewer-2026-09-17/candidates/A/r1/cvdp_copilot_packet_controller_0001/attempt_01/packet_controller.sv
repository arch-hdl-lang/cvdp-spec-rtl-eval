//! ---
//! spec_md: doc/specs/packet_controller.md
//! tags: [packet, fsm, checksum, uart-like]
//! refs: []
//! ---
//!
//! Packet controller FSM: receives fixed 8-byte request packets, validates header and checksum,
//! computes a 16-bit response (add/sub based on opcode), and sends a 5-byte response with checksum.
/// Packet controller top-level FSM. Receives 8-byte request packets and transmits 5-byte responses.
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
  
  logic [3:0] cnt_r;
  logic [7:0] b0;
  logic [7:0] b1;
  logic [7:0] b2;
  logic [7:0] b3;
  logic [7:0] b4;
  logic [7:0] b5;
  logic [7:0] b6;
  logic [7:0] b7;
  logic [7:0] resp0_r;
  logic [7:0] resp1_r;
  logic [7:0] resp2_r;
  logic [7:0] resp3_r;
  logic [7:0] resp4_r;
  logic [2:0] resp_idx_r;
  logic tx_active_r;
  logic [7:0] tx_data_r;
  
  logic [15:0] header16;
  assign header16 = {b0, b1};
  logic [15:0] num1;
  assign num1 = {b2, b3};
  logic [15:0] num2;
  assign num2 = {b4, b5};
  logic [7:0] opcode;
  assign opcode = b6;
  logic [7:0] recv_sum8;
  assign recv_sum8 = 8'((8'((8'((8'((8'((8'((8'(b0 + b1)) + b2)) + b3)) + b4)) + b5)) + b6)) + b7);
  logic header_ok;
  assign header_ok = header16 == 16'd47821;
  logic checksum_ok;
  assign checksum_ok = recv_sum8 == 8'd0;
  logic [15:0] add_res;
  assign add_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 + num2);
  logic [15:0] sub_res;
  assign sub_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 - num2);
  logic [15:0] result16;
  assign result16 = opcode == 8'd0 ? add_res : opcode == 8'd1 ? sub_res : 16'd0;
  logic [7:0] resp_hdr_hi;
  assign resp_hdr_hi = 8'd171;
  logic [7:0] resp_hdr_lo;
  assign resp_hdr_lo = 8'd205;
  logic [7:0] resp_res_hi;
  assign resp_res_hi = result16[15:8];
  logic [7:0] resp_res_lo;
  assign resp_res_lo = result16[7:0];
  logic [7:0] resp_sum8;
  assign resp_sum8 = ((($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) > $bits(resp_res_hi) ? ($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) : $bits(resp_res_hi)) > $bits(resp_res_lo) ? (($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) > $bits(resp_res_hi) ? ($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) : $bits(resp_res_hi)) : $bits(resp_res_lo))'(((($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) > $bits(resp_res_hi) ? ($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo)) : $bits(resp_res_hi))'((($bits(resp_hdr_hi) > $bits(resp_hdr_lo) ? $bits(resp_hdr_hi) : $bits(resp_hdr_lo))'(resp_hdr_hi + resp_hdr_lo)) + resp_res_hi)) + resp_res_lo);
  logic [7:0] resp_checksum;
  assign resp_checksum = (1 > $bits(resp_sum8) ? 1 : $bits(resp_sum8))'(0 - resp_sum8);
  logic [2:0] next_idx;
  assign next_idx = (3 > 1 ? 3 : 1)'(resp_idx_r + 1);
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= S_IDLE;
      cnt_r <= 0;
      b0 <= 0;
      b1 <= 0;
      b2 <= 0;
      b3 <= 0;
      b4 <= 0;
      b5 <= 0;
      b6 <= 0;
      b7 <= 0;
      resp0_r <= 0;
      resp1_r <= 0;
      resp2_r <= 0;
      resp3_r <= 0;
      resp4_r <= 0;
      resp_idx_r <= 0;
      tx_active_r <= 1'b0;
      tx_data_r <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        S_IDLE: begin
          //! Handles RX byte strobes, validates packets with header 0xBACD and zero-sum checksum,
          //! computes result (add/sub) and emits response with header 0xABCD and corrective checksum.
          // capture buffer bytes (b0..b7)
          // response registers
          // checksum
          // TX control regs
          // decoded/derived wires
          // pre-declared combinational helpers (FSM scope)
          // makes overall sum == 0
          // default outputs and defaults
          // collect bytes on rx_valid_i; when the 8th byte is received, go to S_GOT_8_BYTES
          if (rx_valid_i) begin
            unique case (cnt_r)
              0: begin
                b0 <= rx_data_8_i;
              end
              1: begin
                b1 <= rx_data_8_i;
              end
              2: begin
                b2 <= rx_data_8_i;
              end
              3: begin
                b3 <= rx_data_8_i;
              end
              4: begin
                b4 <= rx_data_8_i;
              end
              5: begin
                b5 <= rx_data_8_i;
              end
              6: begin
                b6 <= rx_data_8_i;
              end
              7: begin
                b7 <= rx_data_8_i;
              end
            endcase
            cnt_r <= (4 > 1 ? 4 : 1)'(cnt_r + 1);
          end
        end
        S_RECV_CHECKSUM: begin
          // transition when the 8th byte is being captured (cnt_r == 7 and rx_valid_i)
          // proceed to explicit checksum validation state
          // If both header and checksum OK, build response; otherwise reset to S_IDLE
          // clear counter when returning to idle on invalid packet
          if (!(header_ok && checksum_ok)) begin
            cnt_r <= 0;
          end
        end
        S_BUILD_RESPONSE: begin
          // latch response bytes into regs so the send states drive stable values
          resp0_r <= resp_hdr_hi;
          resp1_r <= resp_hdr_lo;
          resp2_r <= resp_res_hi;
          resp3_r <= resp_res_lo;
          resp4_r <= resp_checksum;
        end
        S_SEND_FIRST_BYTE: begin
          // initialize transmit index and enable tx; set first byte
          resp_idx_r <= 0;
          tx_active_r <= 1'b1;
          tx_data_r <= resp0_r;
        end
        S_RESPONSE_READY: begin
          // on each transmit-done tick, advance or finish
          if (tx_done_tick_i && tx_active_r) begin
            if (resp_idx_r == 4) begin
              // completed last byte
              tx_active_r <= 1'b0;
              resp_idx_r <= 0;
              // clear buffer count so new packet can start fresh
              cnt_r <= 0;
            end else begin
              // advance to next byte and present it
              resp_idx_r <= (3 > 1 ? 3 : 1)'(resp_idx_r + 1);
              if (next_idx == 1) begin
                tx_data_r <= resp1_r;
              end else if (next_idx == 2) begin
                tx_data_r <= resp2_r;
              end else if (next_idx == 3) begin
                tx_data_r <= resp3_r;
              end else if (next_idx == 4) begin
                tx_data_r <= resp4_r;
              end else begin
                tx_data_r <= resp1_r;
              end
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
        if (cnt_r == 7 && rx_valid_i) state_next = S_GOT_8_BYTES;
      end
      S_GOT_8_BYTES: begin
        state_next = S_RECV_CHECKSUM;
      end
      S_RECV_CHECKSUM: begin
        if (header_ok && checksum_ok) state_next = S_BUILD_RESPONSE;
        else if (!(header_ok && checksum_ok)) state_next = S_IDLE;
      end
      S_BUILD_RESPONSE: begin
        state_next = S_SEND_FIRST_BYTE;
      end
      S_SEND_FIRST_BYTE: begin
        state_next = S_RESPONSE_READY;
      end
      S_RESPONSE_READY: begin
        if (!tx_active_r) state_next = S_IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    tx_start_o = tx_active_r;
    tx_data_8_o = tx_data_r;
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
  _auto_tr_S_RECV_CHECKSUM_to_S_BUILD_RESPONSE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_BUILD_RESPONSE);
  _auto_tr_S_RECV_CHECKSUM_to_S_IDLE: cover property (@(posedge clk) state_r == S_RECV_CHECKSUM && state_next == S_IDLE);
  _auto_tr_S_BUILD_RESPONSE_to_S_SEND_FIRST_BYTE: cover property (@(posedge clk) state_r == S_BUILD_RESPONSE && state_next == S_SEND_FIRST_BYTE);
  _auto_tr_S_SEND_FIRST_BYTE_to_S_RESPONSE_READY: cover property (@(posedge clk) state_r == S_SEND_FIRST_BYTE && state_next == S_RESPONSE_READY);
  _auto_tr_S_RESPONSE_READY_to_S_IDLE: cover property (@(posedge clk) state_r == S_RESPONSE_READY && state_next == S_IDLE);
  // synopsys translate_on

endmodule

// once finished, return to idle
