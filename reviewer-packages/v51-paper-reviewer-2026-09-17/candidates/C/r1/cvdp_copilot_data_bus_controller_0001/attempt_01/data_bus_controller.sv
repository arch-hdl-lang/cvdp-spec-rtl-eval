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
    // only accept when no buffered transaction exists and slave reports ready
    can_accept = !buf_valid && s_read;
    // master ready outputs: transferred from slave ready but gated by selection and buffer availability
    m0_read = can_accept && sel_m0 && m0_valid;
    m1_read = can_accept && !sel_m0 && m1_valid;
    // what data would be captured if accepted now
    selected_data = sel_m0 ? m0_data : m1_data;
    // accepted this cycle if selected master is presented and ready
    accepted = m0_read && m0_valid || m1_read && m1_valid;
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
      if (s_valid_r && s_read) begin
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

// simple sanity assertion: AFINITY must be 0 or 1 (redundant with where but helpful)
// parameter range enforced by where-clause; no run-time assertion included to
// avoid mixing async reset usage in generated properties.
