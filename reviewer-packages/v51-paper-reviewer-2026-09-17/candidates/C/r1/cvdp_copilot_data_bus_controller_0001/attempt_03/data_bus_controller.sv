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
  always_comb begin
    // decide which master to service when both present
    if (m0_valid && !m1_valid) begin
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
    // what data would be captured if accepted now
    selected_data = sel_m0 ? m0_data : m1_data;
    // accepted this cycle if selected master is presented and ready
    accepted = m0_ready && m0_valid || m1_ready && m1_valid;
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      buf_data <= 0;
      buf_valid <= 1'b0;
      s_data_r <= 0;
      s_valid_r <= 1'b0;
    end else begin
      // stage the output: s_valid_r and s_data_r reflect buffer from previous cycle
      s_valid_r <= buf_valid;
      s_data_r <= buf_data;
      // clear buffer when slave accepts the staged output
      if (s_valid_r && s_ready) begin
        buf_valid <= 1'b0;
      end else if (accepted) begin
        // capture incoming transaction into buffer
        buf_valid <= 1'b1;
        buf_data <= selected_data;
      end
    end
  end
  // output ports driven from staged registers (one-cycle latency)
  assign s_valid = s_valid_r;
  assign s_data = s_data_r;

endmodule

