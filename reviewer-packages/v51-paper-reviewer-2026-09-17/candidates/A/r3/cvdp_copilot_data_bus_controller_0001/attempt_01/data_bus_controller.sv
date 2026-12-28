//! ---
//! spec_md: doc/specs/data_bus_controller.md
//! tags: [ready_valid, arb, pipeline]
//! ---
//!
//! Data bus controller: two masters (m0, m1) -> single slave. Ready/valid
//! handshake. When both masters assert valid in same cycle, AFINITY chooses
//! which master is accepted. Master-ready follows slave-ready. Accepted
//! transactions are forwarded to the slave with a one-cycle latency.
/// Top-level data-bus controller.
///
/// Forwards one accepted master's 32-bit data to the single slave with
/// a one-cycle latency. Masters' ready signals mirror the slave's ready
/// when the corresponding master can be granted.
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
  input logic s_read,
  output logic s_valid,
  output logic [31:0] s_data
);

  logic both_valid;
  logic grant_m0;
  logic grant_m1;
  // Master 0
  // ready from controller to m0 (named m0_read per spec)
  // Master 1
  // ready from controller to m1 (named m1_read per spec)
  // Slave
  // slave ready (named s_read per spec)
  // Internal registered pipeline stage (1-cycle latency)
  logic s_valid_r;
  logic [31:0] s_data_r;
  // Combinational grant logic
  assign both_valid = m0_valid && m1_valid;
  assign grant_m0 = m0_valid && !m1_valid || both_valid && AFINITY == 0;
  assign grant_m1 = m1_valid && !m0_valid || both_valid && AFINITY == 1;
  // Masters' ready mirrors slave ready when they are the granted master
  assign m0_read = s_read && grant_m0;
  assign m1_read = s_read && grant_m1;
  // Drive outputs from registers (one-cycle latency from acceptance)
  assign s_valid = s_valid_r;
  assign s_data = s_data_r;
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      s_data_r <= 0;
      s_valid_r <= 0;
    end else begin
      // default update: clear s_valid unless a new accepted transaction is captured
      s_valid_r <= 0;
      // Capture accepted transaction (handshake: master valid && m*_read)
      if (m0_valid && m0_read) begin
        s_valid_r <= 1;
        s_data_r <= m0_data;
      end else if (m1_valid && m1_read) begin
        s_valid_r <= 1;
        s_data_r <= m1_data;
      end
    end
  end

endmodule

