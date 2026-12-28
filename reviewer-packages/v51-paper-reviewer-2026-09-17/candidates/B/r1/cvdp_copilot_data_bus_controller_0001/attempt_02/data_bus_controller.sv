module data_bus_controller #(
  parameter AFINITY = 0
  )(
  input         clk      ,
  input         rst_n    ,

  output        m0_ready  ,
  input         m0_valid ,
  input [31:0]  m0_data  ,

  output        m1_ready  ,
  input         m1_valid ,
  input [31:0]  m1_data  ,

  input         s_ready   ,
  output        s_valid  ,
  output [31:0] s_data 
);

// Pipeline with one-cycle arbitration latency
wire m0_ready_w, m1_ready_w;
reg stage0_valid, stage1_valid;
reg [31:0] stage0_data, stage1_data;

// Grant logic: when both masters present choose based on AFINITY
wire grant0 = m0_valid && (!m1_valid || (m1_valid && (AFINITY == 0)));
wire grant1 = m1_valid && (!m0_valid || (m0_valid && (AFINITY == 1)));

// Masters see slave's ready (s_read) and can be accepted only when stage0 is free
assign m0_ready_w = s_ready && !stage0_valid && grant0;
assign m1_ready_w = s_ready && !stage0_valid && grant1;

assign m0_ready = m0_ready_w;
assign m1_ready = m1_ready_w;

// Slave outputs driven from stage1
assign s_valid = stage1_valid;
assign s_data  = stage1_data;

// Next-state combinational signals
wire next_stage1_valid = (stage1_valid && !s_ready) || stage0_valid;
wire [31:0] next_stage1_data = stage0_valid ? stage0_data : stage1_data;
wire next_stage0_valid = (m0_ready_w && m0_valid) || (m1_ready_w && m1_valid);
wire [31:0] next_stage0_data = (m0_ready_w && m0_valid) ? m0_data : m1_data;

// Sequential pipeline registers
always @(posedge clk or negedge rst_n) begin
  if (!rst_n) begin
    stage0_valid <= 1'b0;
    stage1_valid <= 1'b0;
    stage0_data  <= 32'b0;
    stage1_data  <= 32'b0;
  end else begin
    stage1_valid <= next_stage1_valid;
    stage1_data  <= next_stage1_data;

    stage0_valid <= next_stage0_valid;
    stage0_data  <= next_stage0_data;
  end
end

endmodule
