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
  // Combinational ready outputs derived from slave ready and internal state.
  // A master sees ready only when slave is currently ready and this master is
  // the selected/oldest requester and no transfer is already inflight.
  assign m0_ready = s_ready && !inflight && (pending_valid && pending_sel == 0 || !pending_valid && (m0_valid && !m1_valid || m0_valid && m1_valid && AFINITY == 0));
  assign m1_ready = s_ready && !inflight && (pending_valid && pending_sel == 1 || !pending_valid && (m1_valid && !m0_valid || m0_valid && m1_valid && AFINITY == 1));
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      inflight <= 1'b0;
      pending_data <= 0;
      pending_sel <= 0;
      pending_valid <= 1'b0;
    end else begin
      // Default: clear any scheduled pipe outputs unless we schedule below.
      // If a transfer was previously scheduled (inflight), clear the flag now
      // so only one outstanding scheduled transfer exists at a time.
      if (inflight) begin
        inflight <= 1'b0;
      end
      // Immediate acceptance: if nothing pending/inflight and slave is ready,
      // accept a present valid now and schedule the slave output for next cycle.
      if (!inflight && !pending_valid && s_ready) begin
        if (m0_valid && !m1_valid) begin
          inflight <= 1'b1;
        end else if (m1_valid && !m0_valid) begin
          inflight <= 1'b1;
        end else if (m0_valid && m1_valid) begin
          if (AFINITY == 0) begin
            inflight <= 1'b1;
          end else begin
            inflight <= 1'b1;
          end
        end
      end
      // Capture arrival order into pending when no inflight and nothing accepted
      // this cycle. Masters keep asserting valid until their ready is true, so the
      // first master to present valid when we had no pending becomes the owner.
      if (!inflight && !pending_valid) begin
        // If either master held valid but slave not ready (s_ready == 0), latch
        // the requester so it will be served first when s_ready becomes true.
        if ((m0_valid || m1_valid) && !s_ready) begin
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
      end
      // If a pending request exists and slave is ready, schedule it for transfer
      if (!inflight && pending_valid && s_ready) begin
        inflight <= 1'b1;
        pending_valid <= 1'b0;
      end
    end
  end
  always_ff @(posedge clk) begin
    s_valid <= 1'b0;
    s_data <= 0;
    if (!inflight && !pending_valid && s_ready) begin
      if (m0_valid && !m1_valid) begin
        s_valid <= 1'b1;
        s_data <= m0_data;
      end else if (m1_valid && !m0_valid) begin
        s_valid <= 1'b1;
        s_data <= m1_data;
      end else if (m0_valid && m1_valid) begin
        if (AFINITY == 0) begin
          s_valid <= 1'b1;
          s_data <= m0_data;
        end else begin
          s_valid <= 1'b1;
          s_data <= m1_data;
        end
      end
    end
    if (!inflight && pending_valid && s_ready) begin
      s_valid <= 1'b1;
      s_data <= pending_data;
    end
  end

endmodule

