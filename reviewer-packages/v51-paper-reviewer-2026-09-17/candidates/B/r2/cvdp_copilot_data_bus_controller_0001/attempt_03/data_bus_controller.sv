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
  // (kept for compatibility with earlier versions)
  logic accept_m0, accept_m1;
  // temporary next-state ready signals
  logic m0r_tmp, m1r_tmp;

  // next-state (combinational) copies
  logic [1:0] q_valid_n;
  logic [1:0] q_owner_n;
  logic [31:0] q_data0_n;
  logic [31:0] q_data1_n;
  logic out_valid_n;
  logic [31:0] out_data_n;
  logic out_owner_n;

  // (indices used locally inside combinational next-state computation)

  integer tail_i;
  integer head_i;
  integer head2_i;

  // Combinational next-state computation
  always_comb begin
    // Default to current state
    q_valid_n = queue_valid;
    q_owner_n = queue_owner;
    q_data0_n = queue_data[0];
    q_data1_n = queue_data[1];
    out_valid_n = out_valid_q;
    out_data_n = out_data_q;
    out_owner_n = out_owner_q;
    m0r_tmp = 1'b0;
    m1r_tmp = 1'b0;

    // Determine acceptance
    accept_m0 = 1'b0;
    accept_m1 = 1'b0;
    if (m0_valid && m1_valid) begin
      if (AFINITY == 0) accept_m0 = 1'b1;
      else accept_m1 = 1'b1;
    end else begin
      if (m0_valid) accept_m0 = 1'b1;
      if (m1_valid) accept_m1 = 1'b1;
    end

    // Find tail and push
    tail_i = -1;
    if (!q_valid_n[0]) tail_i = 0;
    else if (!q_valid_n[1]) tail_i = 1;

    // initialize head indices to avoid inferred latches
    head_i = -1;
    head2_i = -1;

    if (tail_i != -1) begin
      if (accept_m0) begin
        q_valid_n[tail_i] = 1'b1;
        q_owner_n[tail_i] = 1'b0;
        if (tail_i == 0) q_data0_n = m0_data;
        else q_data1_n = m0_data;
      end else if (accept_m1) begin
        q_valid_n[tail_i] = 1'b1;
        q_owner_n[tail_i] = 1'b1;
        if (tail_i == 0) q_data0_n = m1_data;
        else q_data1_n = m1_data;
      end
    end

    // consumption
    if (out_valid_q && s_ready) begin
      out_valid_n = 1'b0;
    end

    // move head to out if empty
    if (!out_valid_n) begin
      head_i = -1;
      if (q_valid_n[0]) head_i = 0;
      else if (q_valid_n[1]) head_i = 1;

      if (head_i != -1) begin
        out_valid_n = 1'b1;
        if (head_i == 0) begin
          out_data_n = q_data0_n;
          out_owner_n = q_owner_n[0];
          q_valid_n[0] = 1'b0;
        end else begin
          out_data_n = q_data1_n;
          out_owner_n = q_owner_n[1];
          q_valid_n[1] = 1'b0;
        end
      end
    end

    // compute masters ready forwarding
    if (out_valid_n) begin
      if (out_owner_n == 1'b0) m0r_tmp = s_ready;
      else m1r_tmp = s_ready;
    end else begin
      head2_i = -1;
      if (q_valid_n[0]) head2_i = 0;
      else if (q_valid_n[1]) head2_i = 1;
      if (head2_i != -1) begin
        if (q_owner_n[head2_i] == 1'b0) m0r_tmp = s_ready;
        else m1r_tmp = s_ready;
      end else begin
        if (m0_valid && !m1_valid) m0r_tmp = s_ready;
        if (m1_valid && !m0_valid) m1r_tmp = s_ready;
      end
    end
  end

  // Sequential commit of next-state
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
      // Commit next-state
      queue_valid <= q_valid_n;
      queue_owner <= q_owner_n;
      queue_data[0] <= q_data0_n;
      queue_data[1] <= q_data1_n;
      out_valid_q <= out_valid_n;
      out_data_q <= out_data_n;
      out_owner_q <= out_owner_n;
      m0_ready <= m0r_tmp;
      m1_ready <= m1r_tmp;

      // Drive slave outputs to reflect the value being issued next cycle.
      s_valid <= out_valid_n;
      s_data <= out_data_n;
    end
  end

endmodule
