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

  // internal buffer and staging registers
  logic buf_valid;
  logic [31:0] buf_data;
  logic s_valid_r;
  logic [31:0] s_data_r;
  // combinational selection and ready/accept signals
  logic sel_m0;
  logic can_accept;
  logic [31:0] selected_data;
  logic accepted;
  // pending-request tracking to implement first-come-first-served
  logic prev_m0_valid;
  logic prev_m1_valid;
  logic pending0;
  logic pending1;
  logic [31:0] pending0_data;
  logic [31:0] pending1_data;
  // small arrival counter to timestamp request order; 8 bits is ample
  logic [7:0] arrival_ctr;
  logic [7:0] time0;
  logic [7:0] time1;
  always_comb begin
    // decide which master to service when both present
    // prefer any pending requests (first-come-first-served), otherwise
    // service live valids with AFINITY tie-break when simultaneous.
    if (pending0 || pending1) begin
      if (pending0 && !pending1) begin
        sel_m0 = 1'b1;
      end else if (!pending0 && pending1) begin
        sel_m0 = 1'b0;
      end else if (time0 < time1) begin
        // both pending: compare timestamps, tie-break with AFINITY
        sel_m0 = 1'b1;
      end else if (time1 < time0) begin
        sel_m0 = 1'b0;
      end else begin
        sel_m0 = AFINITY == 0 ? 1'b1 : 1'b0;
      end
    end else if (m0_valid && !m1_valid) begin
      sel_m0 = 1'b1;
    end else if (!m0_valid && m1_valid) begin
      sel_m0 = 1'b0;
    end else if (m0_valid && m1_valid) begin
      sel_m0 = AFINITY == 0 ? 1'b1 : 1'b0;
    end else begin
      sel_m0 = 1'b0;
    end
    // only accept when slave is ready and either the buffer is empty
    // or the currently-staged output will be consumed by the slave this cycle.
    // This allows one-slot throughput when the slave accepts and a new
    // master transaction arrives in the same cycle.
    can_accept = !buf_valid || s_valid_r && s_ready;
    // master ready outputs: reflect slave ready when this master would be selected and buffer available
    // ready should not depend on master's valid; it indicates capacity to accept
    // master ready must follow slave's readiness (dependent on s_ready)
    m0_ready = s_ready && can_accept && sel_m0;
    m1_ready = s_ready && can_accept && !sel_m0;
    // what data would be captured if accepted now: if the selected master
    // has a pending latched sample use that, otherwise use live input.
    if (sel_m0) begin
      selected_data = pending0 ? pending0_data : m0_data;
    end else begin
      selected_data = pending1 ? pending1_data : m1_data;
    end
    // accepted this cycle if selected master is presented and ready
    accepted = m0_ready && m0_valid || m1_ready && m1_valid;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      arrival_ctr <= 0;
      buf_data <= 0;
      buf_valid <= 1'b0;
      pending0 <= 1'b0;
      pending0_data <= 0;
      pending1 <= 1'b0;
      pending1_data <= 0;
      prev_m0_valid <= 1'b0;
      prev_m1_valid <= 1'b0;
      s_data_r <= 0;
      s_valid_r <= 1'b0;
      time0 <= 0;
      time1 <= 0;
    end else begin
      // stage the output: s_valid_r and s_data_r reflect buffer from previous cycle
      s_valid_r <= buf_valid;
      s_data_r <= buf_data;
      // capture incoming transaction into buffer when accepted.
      // prioritize capturing a new incoming transaction in the same
      // cycle the slave consumes the previously staged output so the
      // one-slot pipeline can be refilled without losing throughput.
      if (accepted) begin
        // capture incoming transaction into buffer
        buf_valid <= 1'b1;
        buf_data <= selected_data;
      end else if (s_valid_r && s_ready) begin
        // slave consumed staged output and no new incoming was accepted
        buf_valid <= 1'b0;
      end
      // detect rising edges of master valids to record arrival order and
      // latch pending data so FCFS arbitration can prefer earlier arrivals.
      prev_m0_valid <= m0_valid;
      prev_m1_valid <= m1_valid;
      if (m0_valid && !prev_m0_valid) begin
        // new assertion from m0: latch time and sample data
        time0 <= arrival_ctr;
        arrival_ctr <= (8 > 1 ? 8 : 1)'(arrival_ctr + 1);
        pending0_data <= m0_data;
        pending0 <= 1'b1;
      end
      if (m1_valid && !prev_m1_valid) begin
        time1 <= arrival_ctr;
        arrival_ctr <= (8 > 1 ? 8 : 1)'(arrival_ctr + 1);
        pending1_data <= m1_data;
        pending1 <= 1'b1;
      end
      // clear pending when that master completes an accepted handshake
      if (m0_valid && m0_ready) begin
        // m0 will be accepted this cycle if valid & ready; clear pending
        pending0 <= 1'b0;
      end
      if (m1_valid && m1_ready) begin
        pending1 <= 1'b0;
      end
    end
  end
  // output ports driven from staged registers (one-cycle latency)
  assign s_valid = s_valid_r;
  assign s_data = s_data_r;

endmodule

