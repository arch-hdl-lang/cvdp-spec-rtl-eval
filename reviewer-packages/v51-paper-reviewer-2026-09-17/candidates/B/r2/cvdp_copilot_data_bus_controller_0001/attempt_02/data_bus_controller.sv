module data_bus_controller #(
  parameter int AFINITY = 0
) (
  input         clk      ,
  input         rst_n    ,

  output logic        m0_ready  ,
  input         m0_valid ,
  input  [31:0] m0_data  ,

  output logic        m1_ready  ,
  input         m1_valid ,
  input  [31:0] m1_data  ,

  input         s_ready   ,
  output logic        s_valid  ,
  output logic [31:0] s_data 
);

  // Small two-entry request queue. When both masters present a request in
  // the same cycle the AFINITY parameter decides which one is accepted and
  // the other is ignored (per spec). First-come-first-served is implemented
  // by enqueuing requests in arrival order across cycles.

  // queue storage
  logic [1:0] queue_valid; // each entry valid
  logic [1:0] queue_owner; // 0 -> m0, 1 -> m1
  logic [31:0] queue_data [1:0];

  // pipeline stage: accepted entry is presented to slave with one cycle latency
  logic        out_valid_q;      // registered valid presented to slave
  logic [31:0] out_data_q;
  logic        out_owner_q;      // which master owns out_data_q (0 -> m0, 1 -> m1)

  // helpers for combinational/seq decisions
  logic accept_m0, accept_m1;

  // push helper: find tail index (first empty)
  function automatic int find_tail();
    if (!queue_valid[0]) return 0;
    if (!queue_valid[1]) return 1;
    return -1;
  endfunction

  // pop helper: find head index (first valid)
  function automatic int find_head();
    if (queue_valid[0]) return 0;
    if (queue_valid[1]) return 1;
    return -1;
  endfunction

  // small integer helpers used in procedural code
  integer tail_idx;
  integer head_idx;
  integer head2_idx;

  // Registered outputs to slave
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      queue_valid <= 2'b00;
      queue_owner <= 2'b00;
      queue_data[0] <= '0;
      queue_data[1] <= '0;
      out_valid_q <= 1'b0;
      out_data_q <= '0;
      out_owner_q <= 1'b0;
      m0_ready <= 1'b0;
      m1_ready <= 1'b0;
      s_valid <= 1'b0;
      s_data <= '0;
    end else begin
      // default: keep outputs unless changed below
      s_valid <= out_valid_q;
      s_data <= out_data_q;

      // Capture new arrivals into queue. If both arrive same cycle, use AFINITY
      // to pick one and ignore the other (per spec).
      // Determine acceptance this cycle into the queue (not the slave yet)
      accept_m0 <= 1'b0;
      accept_m1 <= 1'b0;

      if (m0_valid && m1_valid) begin
        // simultaneous arrivals: pick based on AFINITY
        if (AFINITY == 0) accept_m0 <= 1'b1;
        else accept_m1 <= 1'b1;
      end else begin
        if (m0_valid) accept_m0 <= 1'b1;
        if (m1_valid) accept_m1 <= 1'b1;
      end

      // Push accepted arrivals into first free queue slot (if available)
      tail_idx <= find_tail();
      if (tail_idx != -1) begin
        if (accept_m0) begin
          queue_valid[tail_idx] <= 1'b1;
          queue_owner[tail_idx] <= 1'b0;
          queue_data[tail_idx] <= m0_data;
        end else if (accept_m1) begin
          queue_valid[tail_idx] <= 1'b1;
          queue_owner[tail_idx] <= 1'b1;
          queue_data[tail_idx] <= m1_data;
        end
      end

      // If slave handshake happened this cycle, consume out register
      if (out_valid_q && s_ready && s_valid) begin
        out_valid_q <= 1'b0;
        // after consumption we'll try to move next queue entry into out on next cycle
      end

      // If out register empty, and queue has an entry, move head into out (issue)
      if (!out_valid_q) begin
        head_idx <= find_head();
        if (head_idx != -1) begin
          out_valid_q <= 1'b1; // will appear to slave next cycle
          out_data_q <= queue_data[head_idx];
          out_owner_q <= queue_owner[head_idx];
          // remove from queue
          queue_valid[head_idx] <= 1'b0;
        end
      end

      // Compute master ready signals: the master that currently owns out register
      // (or the head of queue if out empty) gets the slave ready forwarded.
      m0_ready <= 1'b0;
      m1_ready <= 1'b0;
      if (out_valid_q) begin
        if (out_owner_q == 1'b0) m0_ready <= s_ready;
        else m1_ready <= s_ready;
      end else begin
        head2_idx <= find_head();
        if (head2_idx != -1) begin
          if (queue_owner[head2_idx] == 1'b0) m0_ready <= s_ready;
          else m1_ready <= s_ready;
        end else begin
          // no pending requests: if a master asserts valid alone we may forward s_ready
          // immediately (allow direct acceptance). If both assert, AFINITY handled above.
          if (m0_valid && !m1_valid) m0_ready <= s_ready;
          if (m1_valid && !m0_valid) m1_ready <= s_ready;
        end
      end
    end
  end

endmodule
