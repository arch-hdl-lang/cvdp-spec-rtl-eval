//! ---
//! spec_md: doc/specs/axis_joiner.md
//! tags: [axi_stream, axis_joiner, arbitration]
//! ---
//!
//! AXIS 3-to-1 joiner: round-robin-ish priority (1 then 2 then 3) choosing an input
//! stream and forwarding its tdata/tvalid/tlast to a single m_axis output. One-deep
//! internal buffer to tolerate m_axis back-pressure for a beat in-flight.
/// 3-to-1 AXIS joiner module.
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

  logic sel_valid;
  logic [7:0] sel_data;
  logic sel_last;
  logic [1:0] sel_user;
  logic out_valid;
  logic [7:0] out_data;
  logic out_last;
  logic [1:0] out_user;
  logic transferred_last;
  // Stream 1
  // Stream 2
  // Stream 3
  // Merged output
  // status
  // State register (2-bit)
  logic [1:0] state_r;
  // One-deep buffer to hold a beat when downstream is not ready
  logic buf_valid;
  logic [7:0] buf_tdata;
  logic buf_tlast;
  logic [1:0] buf_tuser;
  // Combinational helpers: which input is selected by current state
  assign sel_valid = state_r == 2'(1) && s_axis_tvalid_1 || state_r == 2'(2) && s_axis_tvalid_2 || state_r == 2'(3) && s_axis_tvalid_3;
  assign sel_data = state_r == 2'(1) ? s_axis_tdata_1 : state_r == 2'(2) ? s_axis_tdata_2 : s_axis_tdata_3;
  assign sel_last = state_r == 2'(1) ? s_axis_tlast_1 : state_r == 2'(2) ? s_axis_tlast_2 : s_axis_tlast_3;
  assign sel_user = state_r == 2'(1) ? 2'(1) : state_r == 2'(2) ? 2'(2) : 2'(3);
  // Output mux: if buffer holds data, present it; otherwise present the selected input
  assign out_valid = buf_valid || sel_valid;
  assign out_data = buf_valid ? buf_tdata : sel_data;
  assign out_last = buf_valid ? buf_tlast : sel_last;
  assign out_user = buf_valid ? buf_tuser : sel_user;
  // Drive outputs combinationally
  assign m_axis_tvalid = out_valid;
  assign m_axis_tdata = out_data;
  assign m_axis_tlast = out_last;
  assign m_axis_tuser = out_user;
  // Input ready: allow input to present data when buffer is free and its stream is active
  assign s_axis_tready_1 = state_r == 2'(1) && !buf_valid;
  assign s_axis_tready_2 = state_r == 2'(2) && !buf_valid;
  assign s_axis_tready_3 = state_r == 2'(3) && !buf_valid;
  // Busy when not IDLE or buffer holds data
  assign busy = state_r != 2'(0) || buf_valid;
  // Combinational transferred_last: the tlast associated with the currently-driven beat
  assign transferred_last = out_last;
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      buf_tdata <= 0;
      buf_tlast <= 1'b0;
      buf_tuser <= 0;
      buf_valid <= 1'b0;
      state_r <= 0;
    end else begin
      // State transitions: choose next stream when idle (priority 1 -> 2 -> 3)
      if (state_r == 2'(0)) begin
        if (s_axis_tvalid_1) begin
          state_r <= 2'(1);
        end else if (s_axis_tvalid_2) begin
          state_r <= 2'(2);
        end else if (s_axis_tvalid_3) begin
          state_r <= 2'(3);
        end
      end
      // Capture from selected input into buffer when it presents data and buffer free
      if (state_r == 2'(1) && s_axis_tvalid_1 && s_axis_tready_1) begin
        buf_tdata <= s_axis_tdata_1;
        buf_tlast <= s_axis_tlast_1;
        buf_tuser <= 2'(1);
        buf_valid <= 1'b1;
      end
      if (state_r == 2'(2) && s_axis_tvalid_2 && s_axis_tready_2) begin
        buf_tdata <= s_axis_tdata_2;
        buf_tlast <= s_axis_tlast_2;
        buf_tuser <= 2'(2);
        buf_valid <= 1'b1;
      end
      if (state_r == 2'(3) && s_axis_tvalid_3 && s_axis_tready_3) begin
        buf_tdata <= s_axis_tdata_3;
        buf_tlast <= s_axis_tlast_3;
        buf_tuser <= 2'(3);
        buf_valid <= 1'b1;
      end
      // Consume when downstream accepts
      if (m_axis_tready && m_axis_tvalid) begin
        // If we consumed a buffered beat, clear it
        if (buf_valid) begin
          buf_valid <= 1'b0;
        end
        // If the beat transferred was the packet last, go back to IDLE
        if (transferred_last) begin
          state_r <= 2'(0);
        end
      end
    end
  end

endmodule

