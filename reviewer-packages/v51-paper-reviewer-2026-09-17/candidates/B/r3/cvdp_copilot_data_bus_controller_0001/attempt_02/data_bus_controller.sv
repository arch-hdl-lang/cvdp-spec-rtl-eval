module data_bus_controller #(
  parameter AFINITY = 0
  )(
  input         clk      ,
  input         rst_n    ,

  // Master 0 interface
  output logic        m0_ready  ,
  input         m0_valid ,
  input [31:0]  m0_data  ,

  // Master 1 interface
  output logic        m1_ready  ,
  input         m1_valid ,
  input [31:0]  m1_data  ,

  // Slave interface
  input         s_ready   ,
  output logic        s_valid  ,
  output logic [31:0] s_data 
);

// Arbitration: if both masters valid in same cycle, use AFINITY to choose (0->m0, 1->m1)
logic both_valid;
logic sel0;
logic sel1;

assign both_valid = m0_valid && m1_valid;
assign sel0 = both_valid ? (AFINITY == 0) : m0_valid;
assign sel1 = both_valid ? (AFINITY == 1) : m1_valid;

// Masters ready forwarded from slave ready but masked by selection
assign m0_ready = s_ready & sel0;
assign m1_ready = s_ready & sel1;

// One-cycle latency: capture acceptance condition this cycle and present to slave next cycle
logic accept_now_q;
logic [31:0] accept_data_q;

always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    s_valid <= 1'b0;
    s_data <= 32'd0;
    accept_now_q <= 1'b0;
    accept_data_q <= 32'd0;
  end else begin
    // Evaluate acceptance this cycle: slave ready and selected master is valid
    logic accept_now;
    logic [31:0] accept_data;
    accept_now = 1'b0;
    accept_data = 32'd0;
    if (s_ready) begin
      if (sel0 && m0_valid) begin
        accept_now = 1'b1;
        accept_data = m0_data;
      end else if (sel1 && m1_valid) begin
        accept_now = 1'b1;
        accept_data = m1_data;
      end
    end

    // Register and present to slave next cycle (one-cycle latency)
    accept_now_q <= accept_now;
    accept_data_q <= accept_data;
    s_valid <= accept_now_q;
    s_data <= accept_data_q;
  end
end

endmodule
