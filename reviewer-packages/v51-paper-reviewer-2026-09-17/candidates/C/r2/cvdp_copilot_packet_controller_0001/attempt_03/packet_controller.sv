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

  typedef enum logic [1:0] {
    S_IDLE = 2'd0,
    S_CHECK = 2'd1,
    S_SEND = 2'd2,
    S_WAIT = 2'd3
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
          // result computation helpers
          // response checksum computed from header and result bytes
          // FSM states: compacted to reduce response latency
          // collect incoming bytes; clear on rx_reset_flag
          if (rx_reset_flag) begin
            rx_count <= 0;
            rx_reset_flag <= 1'b0;
          end else if (rx_valid_i) begin
            buffer[rx_count] <= rx_data_8_i;
            rx_count <= rx_count + 1;
          end
        end
        S_CHECK: begin
          // when the 8th byte has been accepted (rx_count was 7 before increment)
          // this state executes one cycle after the final byte write so buffer[] is stable
          // valid header and checksum -> build response and start sending first byte
          if (hdr16 == 16'd47821 && recv_sum8 == 8'd0) begin
            // build response bytes
            resp_buf[0] <= 8'd171;
            resp_buf[1] <= 8'd205;
            resp_buf[2] <= result16[15:8];
            resp_buf[3] <= result16[7:0];
            resp_buf[4] <= resp_checksum;
            // initialize tx and present first byte immediately
            tx_index <= 0;
            tx_data_reg <= 8'd171;
            // present first header byte
            tx_active <= 1'b1;
          end else begin
            // one-cycle start pulse
            // invalid packet -> reset receive state
            rx_reset_flag <= 1'b1;
          end
        end
        S_WAIT: begin
          // always go to WAIT after attempting to send (either started or error)
          // clear the one-cycle start pulse
          tx_active <= 1'b0;
          // when transmitter finishes a byte, either prepare next byte or finish
          if (tx_done_tick_i) begin
            if (tx_index == 4) begin
              // last byte transmitted; mark receive buffer reset for next packet
              tx_index <= 0;
              rx_reset_flag <= 1'b1;
            end else begin
              // preload next byte and advance index; SEND will pulse tx_active
              tx_data_reg <= resp_buf[tx_index + 1];
              tx_index <= tx_index + 1;
            end
          end
        end
        S_SEND: begin
          // present preloaded byte and pulse tx_start for one cycle
          tx_active <= 1'b1;
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      S_IDLE: begin
        if (rx_valid_i && rx_count == 7) state_next = S_CHECK;
      end
      S_CHECK: begin
        state_next = S_WAIT;
      end
      S_WAIT: begin
        if (rx_reset_flag && 1'b1) state_next = S_IDLE;
        else if (tx_done_tick_i && tx_index != 4) state_next = S_SEND;
      end
      S_SEND: begin
        state_next = S_WAIT;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    unique case (state_r)
      S_IDLE: begin
      end
      S_CHECK: begin
      end
      S_WAIT: begin
      end
      S_SEND: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_S_IDLE: cover property (@(posedge clk) state_r == S_IDLE);
  _auto_reach_S_CHECK: cover property (@(posedge clk) state_r == S_CHECK);
  _auto_reach_S_SEND: cover property (@(posedge clk) state_r == S_SEND);
  _auto_reach_S_WAIT: cover property (@(posedge clk) state_r == S_WAIT);
  _auto_tr_S_IDLE_to_S_CHECK: cover property (@(posedge clk) state_r == S_IDLE && state_next == S_CHECK);
  _auto_tr_S_CHECK_to_S_WAIT: cover property (@(posedge clk) state_r == S_CHECK && state_next == S_WAIT);
  _auto_tr_S_WAIT_to_S_IDLE: cover property (@(posedge clk) state_r == S_WAIT && state_next == S_IDLE);
  _auto_tr_S_WAIT_to_S_SEND: cover property (@(posedge clk) state_r == S_WAIT && state_next == S_SEND);
  _auto_tr_S_SEND_to_S_WAIT: cover property (@(posedge clk) state_r == S_SEND && state_next == S_WAIT);
  // synopsys translate_on

endmodule

// tx_data_reg already preloaded by WAIT state (or by CHECK for first byte)
// outputs
