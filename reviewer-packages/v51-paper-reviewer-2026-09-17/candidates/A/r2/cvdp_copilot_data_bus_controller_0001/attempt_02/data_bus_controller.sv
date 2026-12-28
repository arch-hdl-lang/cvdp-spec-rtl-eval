//! ---
//! spec_md: doc/specs/data_bus_controller.md
//! tags: [arbiter, ready_valid, pipeline]
//! refs:
//!   - "CVDP problem cvdp_copilot_data_bus_controller_0001"
//! ---
//!
//! One-cycle-latency data bus controller arbitrating two masters (m0, m1)
//! onto a single slave using ready/valid handshake. When both masters
//! present valid in the same cycle, the parameter AFINITY selects which
//! master's transaction is accepted; the other is ignored. Masters' ready
//! is derived from the slave ready but gated to enforce single acceptance
//! and 1-cycle buffer occupancy.
/// Data-bus controller: arbitrates two master ready/valid lanes to one slave.
module data_bus_controller #(
  parameter int AFINITY = 0
) (
  input logic clk,
  input logic rst_n,
  output logic m0_read,
  input logic m0_valid,
  input logic [31:0] m0_data,
  output logic m1_read,
  input logic m1_valid,
  input logic [31:0] m1_data,
  input logic s_ready,
  output logic s_valid,
  output logic [31:0] s_data
);

  logic both_valid;
  // Master 0 interface (names preserved from the provided SV prototype)
  // ready from controller to master0
  // valid from master0
  // Master 1 interface
  // ready from controller to master1
  // valid from master1
  // Slave interface: use signal name expected by the harness
  // ready from slave
  // valid to slave
  //! Controller internal doc: one-entry buffer implements one-cycle latency.
  // Internal 1-cycle buffer (registers)
  logic buf_valid;
  logic [31:0] buf_data;
  // Combinational helpers
  assign both_valid = m0_valid && m1_valid;
  // Masters' ready follows slave ready but is masked when both masters
  // present to enforce AFINITY selection; also disallow acceptance when
  // internal buffer is occupied.
  assign m0_read = s_ready && !buf_valid && !(both_valid && AFINITY == 1);
  assign m1_read = s_ready && !buf_valid && !(both_valid && AFINITY == 0);
  // Present buffered transaction to slave one cycle after acceptance
  assign s_valid = buf_valid;
  assign s_data = buf_data;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      buf_data <= 0;
      buf_valid <= 0;
    end else begin
      // If buffer holds data and slave is ready, handshake completes and
      // buffer is released.
      if (buf_valid && s_ready) begin
        buf_valid <= 1'b0;
      end else if (!buf_valid) begin
        // If buffer is empty, accept an incoming master transaction (if any)
        if (m0_valid && m0_read) begin
          buf_valid <= 1'b1;
          buf_data <= m0_data;
        end else if (m1_valid && m1_read) begin
          buf_valid <= 1'b1;
          buf_data <= m1_data;
        end
      end
    end
  end

endmodule

