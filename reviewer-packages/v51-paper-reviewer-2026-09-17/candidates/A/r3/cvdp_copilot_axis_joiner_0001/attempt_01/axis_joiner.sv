//! ---
//! spec_md: doc/specs/axis_joiner.md
//! tags: [axi_stream, axis_joiner, arbitration]
//! ---
//!
//! 3-to-1 AXIS joiner. Merges three AXIS inputs into a single AXIS output
//! using a simple prioritized (1 -> 2 -> 3) selection. Buffers one beat
//! when downstream backpressure stalls the transfer.
/// 3-to-1 AXIS joiner module.
///
/// Selects among three s_axis inputs and forwards to single m_axis output.
module axis_joiner (
  input logic clk,
  input logic rst,
  input logic [7:0] s_axis_tdata_1,
  input logic s_axis_tvalid_1,
  output logic s_axis_tready_1,
  input logic s_axis_tlast_1,
  input logic [7:0] s_axis_tdata_2,
  input logic s_axis_tvalid_2,
  output logic s_axis_tready_2,
  input logic s_axis_tlast_2,
  input logic [7:0] s_axis_tdata_3,
  input logic s_axis_tvalid_3,
  output logic s_axis_tready_3,
  input logic s_axis_tlast_3,
  output logic [7:0] m_axis_tdata,
  output logic m_axis_tvalid,
  input logic m_axis_tready,
  output logic m_axis_tlast,
  output logic [1:0] m_axis_tuser,
  output logic busy
);

  logic choose_1;
  logic choose_2;
  logic choose_3;
  logic [7:0] out_data;
  logic out_last;
  logic [1:0] out_user;
  // asynchronous active-high reset
  // AXIS inputs
  // AXIS master output
  // status
  // state register (2-bit)
  logic [1:0] state_r;
  // single-beat buffer to hold data when downstream stalls
  logic buf_valid;
  logic [7:0] buf_data;
  logic buf_last;
  logic [1:0] buf_user;
  // Priority selection when idle
  assign choose_1 = s_axis_tvalid_1;
  assign choose_2 = !s_axis_tvalid_1 && s_axis_tvalid_2;
  assign choose_3 = !s_axis_tvalid_1 && !s_axis_tvalid_2 && s_axis_tvalid_3;
  // Output mux: prefer buffered data if present
  assign out_data = buf_valid ? buf_data : state_r != 2'd0 ? state_r == 2'd1 ? s_axis_tdata_1 : state_r == 2'd2 ? s_axis_tdata_2 : s_axis_tdata_3 : 0;
  assign out_last = buf_valid ? buf_last : state_r != 2'd0 ? state_r == 2'd1 ? s_axis_tlast_1 : state_r == 2'd2 ? s_axis_tlast_2 : s_axis_tlast_3 : 1'b0;
  assign out_user = buf_valid ? buf_user : state_r != 2'd0 ? state_r == 2'd1 ? 2'd1 : state_r == 2'd2 ? 2'd2 : 2'd3 : 0;
  // drive outputs combinationally
  assign m_axis_tdata = out_data;
  assign m_axis_tlast = out_last;
  assign m_axis_tuser = out_user;
  assign m_axis_tvalid = buf_valid ? 1'b1 : state_r != 2'd0 && (state_r == 2'd1 ? s_axis_tvalid_1 : state_r == 2'd2 ? s_axis_tvalid_2 : s_axis_tvalid_3);
  // tready behavior: allow the chosen/active stream to present data when not already buffering
  // In IDLE, present ready to the highest-priority valid stream so we can latch its first beat even if downstream is not ready
  assign s_axis_tready_1 = state_r == 2'd0 && choose_1 && !buf_valid || state_r == 2'd1 && !buf_valid;
  assign s_axis_tready_2 = state_r == 2'd0 && choose_2 && !buf_valid || state_r == 2'd2 && !buf_valid;
  assign s_axis_tready_3 = state_r == 2'd0 && choose_3 && !buf_valid || state_r == 2'd3 && !buf_valid;
  // busy when not idle or when buffer holds a beat
  assign busy = state_r != 2'd0 || buf_valid;
  // Sequential datapath handling transfers and buffering
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      buf_data <= 0;
      buf_last <= 1'b0;
      buf_user <= 0;
      buf_valid <= 1'b0;
      state_r <= 2'd0;
    end else begin
      // Reset handled by resets on regs
      // If idle, capture start of a packet based on priority and handshake
      if (state_r == 2'd0) begin
        if (choose_1 && s_axis_tready_1 && s_axis_tvalid_1) begin
          // start stream 1
          state_r <= 2'd1;
          // If downstream not ready, capture this beat into buffer
          if (!m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_1;
            buf_last <= s_axis_tlast_1;
            buf_user <= 2'd1;
          end
          // If this beat is last and downstream is ready (handshake completes), return to idle
          if (s_axis_tlast_1 && m_axis_tready) begin
            state_r <= 2'd0;
          end
        end else if (choose_2 && s_axis_tready_2 && s_axis_tvalid_2) begin
          state_r <= 2'd2;
          if (!m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_2;
            buf_last <= s_axis_tlast_2;
            buf_user <= 2'd2;
          end
          if (s_axis_tlast_2 && m_axis_tready) begin
            state_r <= 2'd0;
          end
        end else if (choose_3 && s_axis_tready_3 && s_axis_tvalid_3) begin
          state_r <= 2'd3;
          if (!m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_3;
            buf_last <= s_axis_tlast_3;
            buf_user <= 2'd3;
          end
          if (s_axis_tlast_3 && m_axis_tready) begin
            state_r <= 2'd0;
          end
        end
      end else if (buf_valid) begin
        // Active stream: if buffer holds a beat waiting for downstream, wait for m_axis_tready
        if (m_axis_tready) begin
          // complete downstream handshake: release buffer
          buf_valid <= 1'b0;
          // if buffered beat was last, end packet and return to idle
          if (buf_last) begin
            state_r <= 2'd0;
          end
        end
      end else if (state_r == 2'd1) begin
        // No buffered beat: try to accept next beat from the active stream
        if (s_axis_tvalid_1 && s_axis_tready_1) begin
          if (!m_axis_tready) begin
            // downstream stalled: capture
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_1;
            buf_last <= s_axis_tlast_1;
            buf_user <= 2'd1;
          end else if (s_axis_tlast_1) begin
            // forwarded directly (m_axis handshake completes this cycle)
            state_r <= 2'd0;
          end
        end
      end else if (state_r == 2'd2) begin
        if (s_axis_tvalid_2 && s_axis_tready_2) begin
          if (!m_axis_tready) begin
            buf_valid <= 1'b1;
            buf_data <= s_axis_tdata_2;
            buf_last <= s_axis_tlast_2;
            buf_user <= 2'd2;
          end else if (s_axis_tlast_2) begin
            state_r <= 2'd0;
          end
        end
      end else if (s_axis_tvalid_3 && s_axis_tready_3) begin
        // state_r == 2'd3
        if (!m_axis_tready) begin
          buf_valid <= 1'b1;
          buf_data <= s_axis_tdata_3;
          buf_last <= s_axis_tlast_3;
          buf_user <= 2'd3;
        end else if (s_axis_tlast_3) begin
          state_r <= 2'd0;
        end
      end
    end
  end

endmodule

