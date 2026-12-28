//! ---
//! spec_md: doc/specs/packet_controller.md
//! tags: [packet, fsm, checksum]
//! refs:
//!   - "Problem: cvdp_copilot_packet_controller_0001"
//! ---
//!
//! Packet controller FSM: receives 8-byte request packets, validates header and checksum,
//! computes a 16-bit arithmetic response (add/sub/zero) and transmits a 5-byte response with checksum.
/// Top-level packet controller FSM handling RX capture, validation, response build, and TX send.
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
  
  logic [7:0] b0;
  logic [7:0] b1;
  logic [7:0] b2;
  logic [7:0] b3;
  logic [7:0] b4;
  logic [7:0] b5;
  logic [7:0] b6;
  logic [7:0] b7;
  logic [2:0] count_r;
  logic [15:0] in_sum_r;
  logic [7:0] r0;
  logic [7:0] r1;
  logic [7:0] r2;
  logic [7:0] r3;
  logic [7:0] r4;
  logic tx_active;
  logic [2:0] tx_idx;
  logic [7:0] tx_data_reg;
  logic tx_done_prev;
  
  logic [15:0] header;
  assign header = {b0, b1};
  logic [15:0] num1;
  assign num1 = {b2, b3};
  logic [15:0] num2;
  assign num2 = {b4, b5};
  logic [7:0] opcode;
  assign opcode = b6;
  logic [7:0] in_ck;
  assign in_ck = b7;
  logic [7:0] in_sum8;
  assign in_sum8 = 8'(in_sum_r);
  logic checksum_ok;
  assign checksum_ok = in_sum8 == 0;
  logic [15:0] add_res;
  assign add_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 + num2);
  logic [15:0] sub_res;
  assign sub_res = ($bits(num1) > $bits(num2) ? $bits(num1) : $bits(num2))'(num1 - num2);
  logic [15:0] result_16;
  assign result_16 = opcode == 8'd0 ? add_res : opcode == 8'd1 ? sub_res : 0;
  logic [7:0] resp0;
  assign resp0 = 8'd171;
  logic [7:0] resp1;
  assign resp1 = 8'd205;
  logic [7:0] resp2;
  assign resp2 = result_16[15:8];
  logic [7:0] resp3;
  assign resp3 = result_16[7:0];
  logic [15:0] sum16;
  assign sum16 = 16'((16'((16'(16'($unsigned(resp0)) + 16'($unsigned(resp1)))) + 16'($unsigned(resp2)))) + 16'($unsigned(resp3)));
  logic [7:0] resp4;
  assign resp4 = 8'(8'($unsigned(0)) - 8'(sum16));
  logic tick_edge;
  assign tick_edge = tx_done_tick_i && !tx_done_prev;
  logic goto_build;
  assign goto_build = header == 16'd47821 && 8'(in_sum_r) == 0;
  logic header_ok;
  assign header_ok = header == 16'd47821;
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      state_r <= S_IDLE;
      b0 <= 0;
      b1 <= 0;
      b2 <= 0;
      b3 <= 0;
      b4 <= 0;
      b5 <= 0;
      b6 <= 0;
      b7 <= 0;
      count_r <= 0;
      in_sum_r <= 0;
      r0 <= 0;
      r1 <= 0;
      r2 <= 0;
      r3 <= 0;
      r4 <= 0;
      tx_active <= 1'b0;
      tx_idx <= 0;
      tx_data_reg <= 0;
      tx_done_prev <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        S_IDLE: begin
          //! Implements the 7-state packet RX/TX controller from the spec. Uses a small 8-byte capture
          //! buffer, validates a 16'hBACD header and an 8-bit zero-sum checksum, computes a 16-bit
          //! result for opcode 0x00 (add) and 0x01 (sub), and sends a 5-byte response with header 16'hABCD.
          // strobe when rx_data_8_i is valid this cycle
          // pulses when a transmitted byte completes
          // high while transmitting the response
          // Capture buffer bytes (use scalars to avoid multi-dimensional SV declarations)
          // number of bytes captured so far (0..7)
          // Incoming parsing and checksum accumulation
          // running sum of received bytes
          // Response storage bytes and TX control (scalars)
          // index of next byte to send (0..4)
          // current tx data output register
          // previous-cycle sample of tx_done_tick_i
          // Parsed fields (combinational views of captured bytes)
          // combinational helpers
          // visible combinational signals used across blocks
          // FSM states
          // default outputs
          // Accept incoming bytes into the capture buffer while idle.
          // update previous tx_done sample for edge detection
          tx_done_prev <= tx_done_tick_i;
          if (rx_valid_i) begin
            // store incoming byte at current index
            if (count_r == 0) begin
              b0 <= rx_data_8_i;
            end else if (count_r == 1) begin
              b1 <= rx_data_8_i;
            end else if (count_r == 2) begin
              b2 <= rx_data_8_i;
            end else if (count_r == 3) begin
              b3 <= rx_data_8_i;
            end else if (count_r == 4) begin
              b4 <= rx_data_8_i;
            end else if (count_r == 5) begin
              b5 <= rx_data_8_i;
            end else if (count_r == 6) begin
              b6 <= rx_data_8_i;
            end else if (count_r == 7) begin
              b7 <= rx_data_8_i;
            end
            // accumulate sum (zero-extend to 16 bits before adding)
            in_sum_r <= 16'(in_sum_r + 16'($unsigned(rx_data_8_i)));
            // increment count
            count_r <= (3 > 1 ? 3 : 1)'(count_r + 1);
          end
        end
        S_RECV_CHECKSUM: begin
          // when the 8th byte is captured (count_r == 7 and rx_valid_i this cycle), advance
          // move straight to checksum state (validation done by scope-level lets)
          // latch previous tx_done sample (keep consistent across states)
          tx_done_prev <= tx_done_tick_i;
        end
        S_BUILD_RESPONSE: begin
          // DO NOT clear captured bytes or running sum here — keep them stable for BUILD_RESPONSE
          // compute result and response bytes combinationally, then store into response regs on seq entry
          r0 <= resp0;
          r1 <= resp1;
          r2 <= resp2;
          r3 <= resp3;
          r4 <= resp4;
        end
        S_SEND_FIRST_BYTE: begin
          tx_done_prev <= tx_done_tick_i;
          // start transmission: assert active and drive first byte
          tx_active <= 1'b1;
          tx_idx <= 0;
          tx_data_reg <= r0;
        end
        S_RESPONSE_READY: begin
          // update previous-sample
          tx_done_prev <= tx_done_tick_i;
          if (tick_edge) begin
            if (tx_idx == 4) begin
              // last byte finished transmission: deactivate and return to idle
              tx_active <= 1'b0;
              tx_idx <= 0;
              tx_data_reg <= 0;
              // clear capture buffer and running sum now that response has been produced
              count_r <= 0;
              in_sum_r <= 0;
              b0 <= 0;
              b1 <= 0;
              b2 <= 0;
              b3 <= 0;
              b4 <= 0;
              b5 <= 0;
              b6 <= 0;
              b7 <= 0;
            end else begin
              // advance to next byte and drive it out
              tx_idx <= (3 > 1 ? 3 : 1)'(tx_idx + 1);
              // select next response byte
              if (tx_idx == 0) begin
                tx_data_reg <= r1;
              end else if (tx_idx == 1) begin
                tx_data_reg <= r2;
              end else if (tx_idx == 2) begin
                tx_data_reg <= r3;
              end else if (tx_idx == 3) begin
                tx_data_reg <= r4;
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
        if (rx_valid_i && count_r == 7) state_next = S_GOT_8_BYTES;
      end
      S_GOT_8_BYTES: begin
        state_next = S_RECV_CHECKSUM;
      end
      S_RECV_CHECKSUM: begin
        if (goto_build) state_next = S_BUILD_RESPONSE;
        else if (!goto_build) state_next = S_IDLE;
      end
      S_BUILD_RESPONSE: begin
        state_next = S_SEND_FIRST_BYTE;
      end
      S_SEND_FIRST_BYTE: begin
        state_next = S_RESPONSE_READY;
      end
      S_RESPONSE_READY: begin
        if (!tx_active) state_next = S_IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    tx_data_8_o = tx_data_reg;
    tx_start_o = tx_active;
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

