module data_bus_controller #(
  parameter AFINITY = 0
  )(
  input         clk      ,
  input         rst_n    ,

  output logic        m0_read  ,
  input         m0_valid ,
  input [31:0]  m0_data  ,

  output logic        m1_read  ,
  input         m1_valid ,
  input [31:0]  m1_data  ,

  input         s_read   ,
  output logic        s_valid  ,
  output logic [31:0] s_data 
);

// Arbitration: if both masters valid in same cycle, use AFINITY to choose (0->m0, 1->m1)
wire both_valid = m0_valid && m1_valid;
wire sel0 = both_valid ? (AFINITY == 0) : m0_valid;
wire sel1 = both_valid ? (AFINITY == 1) : m1_valid;

// Masters ready forwarded from slave ready but masked by selection
assign m0_read = s_read & sel0;
assign m1_read = s_read & sel1;

// One-cycle latency: capture accepted transaction and present to slave next cycle
always_ff @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    s_valid <= 1'b0;
    s_data <= 32'd0;
  end else begin
    // Acceptance condition: s_read asserted and master valid and selected
    logic accept_now;
    logic [31:0] accept_data;
    accept_now = 1'b0;
    accept_data = 32'd0;
    if (s_read) begin
      if (sel0 && m0_valid) begin
        accept_now = 1'b1;
        accept_data = m0_data;
      end else if (sel1 && m1_valid) begin
        accept_now = 1'b1;
        accept_data = m1_data;
      end
    end

    // Present to slave next cycle (one-cycle latency)
    s_valid <= accept_now;
    s_data <= accept_data;
  end
end

endmodule
