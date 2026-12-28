//! ---
//! spec_md: doc/specs/data_bus_controller.md
//! tags: [ready_valid, arbitration, single_slave]
//! ---
//!
//! Single-slave data bus controller: accepts transactions from two independent
//! masters (m0, m1) using ready/valid and forwards them to a single slave.
//! First-come-first-served ordering is preserved when masters assert valid on
//! different cycles; simultaneous arrivals are resolved by the AFINITY
//! parameter (0 -> m0 wins, 1 -> m1 wins). Design latency is one cycle: a
//! successful master handshake in cycle t produces s_valid/s_data visible in
//! cycle t+1.
/// Data bus controller for two masters -> one slave arbitration.
module data_bus_controller #(
  parameter int AFINITY = 0
) (
  input logic clk,
  input logic rst_n,
  output logic m0_ready,
  input logic m0_valid,
  input logic [31:0] m0_data,
  output logic m1_ready,
  input logic m1_valid,
  input logic [31:0] m1_data,
  input logic s_ready,
  output logic s_valid,
  output logic [31:0] s_data
);

  logic accept_m0;
  logic accept_m1;
  // 0 selects m0 on simultaneous arrivals, 1 selects m1
  // Master 0 (benchmark interface name: m0_ready is ready output)
  // ready to master 0
  // Master 1
  // ready to master 1
  // Slave side (1-cycle latency outputs). s_ready is the slave's ready input.
  // slave ready
  // visible next cycle
  // visible next cycle
  // Internal state: pending request (first-come) and one-cycle inflight marker
  logic pending_valid;
  logic [0:0] pending_sel;
  // 0 => m0, 1 => m1
  logic [31:0] pending_data;
  logic inflight;
  // set when a transfer is scheduled, cleared next cycle
  // Combinational accept signals (computed from current inputs & state)
  assign accept_m0 = s_ready && !inflight && (pending_valid && pending_sel == 0 || !pending_valid && (m0_valid && !m1_valid || m0_valid && m1_valid && AFINITY == 0));
  assign accept_m1 = s_ready && !inflight && (pending_valid && pending_sel == 1 || !pending_valid && (m1_valid && !m0_valid || m0_valid && m1_valid && AFINITY == 1));
  // Ready outputs: reflect slave readiness when this master may be accepted.
  // A master sees ready when slave is ready, there is no inflight transfer,
  // and either there is no pending owner or the pending owner is this master.
  assign m0_ready = s_ready && !inflight && (!pending_valid || pending_sel == 0);
  assign m1_ready = s_ready && !inflight && (!pending_valid || pending_sel == 1);
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      inflight <= 1'b0;
      pending_data <= 0;
      pending_sel <= 0;
      pending_valid <= 1'b0;
    end else begin
      // Default: clear any scheduled pipe outputs unless we schedule below.
      // Clear inflight if it was set in the previous cycle (single-cycle marker)
      if (inflight) begin
        inflight <= 1'b0;
      end
      // If we can accept immediately (slave ready and no inflight), prefer
      // combinationally-determined accept_m0/accept_m1 which encode AFINITY.
      if (accept_m0) begin
        inflight <= 1'b1;
      end else if (accept_m1) begin
        // consuming any pending (should be none) left unchanged
        inflight <= 1'b1;
      end
      // Capture arrival order into pending when slave not ready and nothing
      // inflight and nothing already pending.
      if (!inflight && !pending_valid && !s_ready) begin
        if (m0_valid && !m1_valid) begin
          pending_sel <= 0;
          pending_data <= m0_data;
          pending_valid <= 1'b1;
        end else if (m1_valid && !m0_valid) begin
          pending_sel <= 1;
          pending_data <= m1_data;
          pending_valid <= 1'b1;
        end else if (m0_valid && m1_valid) begin
          if (AFINITY == 0) begin
            pending_sel <= 0;
            pending_data <= m0_data;
          end else begin
            pending_sel <= 1;
            pending_data <= m1_data;
          end
          pending_valid <= 1'b1;
        end
      end
      // If a pending request exists and slave is ready and no inflight, schedule it
      if (!inflight && pending_valid && s_ready) begin
        inflight <= 1'b1;
        pending_valid <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    s_valid <= 1'b0;
    s_data <= 0;
    if (accept_m0) begin
      s_valid <= 1'b1;
      s_data <= m0_data;
    end else if (accept_m1) begin
      s_valid <= 1'b1;
      s_data <= m1_data;
    end
    if (!inflight && pending_valid && s_ready) begin
      s_valid <= 1'b1;
      s_data <= pending_data;
    end
  end

endmodule

