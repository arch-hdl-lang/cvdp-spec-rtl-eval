module static_branch_predict #(
  localparam [6:0] OPCODE_BRANCH = 7'd99,
  localparam [6:0] OPCODE_JAL = 7'd111,
  localparam [6:0] OPCODE_JALR = 7'd103
) (
  input logic [31:0] fetch_rdata_i,
  input logic [31:0] fetch_pc_i,
  input logic fetch_valid_i,
  input logic [31:0] register_addr_i,
  output logic predict_branch_taken_o,
  output logic [31:0] predict_branch_pc_o
);

  logic [31:0] instr;
  logic [6:0] opcode;
  logic [31:0] imm_j_type;
  logic [31:0] imm_i_type;
  logic [31:0] imm_b_type;
  logic instr_is_jal;
  logic instr_is_jalr;
  logic instr_is_branch;
  logic [31:0] branch_imm;
  // ports
  // extra register address input (testbench reference). Present but unused by combinational predictor.
  // changed to 32 bits to match testbench
  // local params (opcodes)
  // alias
  assign instr = fetch_rdata_i;
  assign opcode = instr[6:0];
  // immediate extraction (sign-extended to 32 bits)
  // J-type (JAL): imm = {instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}
  assign imm_j_type = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'd0};
  // I-type (JALR immediate in instr[31:20])
  assign imm_i_type = {{20{instr[31]}}, instr[31:20]};
  // B-type (branch): imm = {instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}
  assign imm_b_type = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'd0};
  // identify instruction classes
  assign instr_is_jal = opcode == OPCODE_JAL;
  assign instr_is_jalr = opcode == OPCODE_JALR;
  assign instr_is_branch = opcode == OPCODE_BRANCH;
  // branch taken decision per static predictor
  // - Jumps (JAL, JALR) always predicted taken
  // - Branches predicted taken when branch immediate is negative (sign bit == 1)
  assign branch_imm = instr_is_jal ? imm_j_type : instr_is_jalr ? imm_i_type : imm_b_type;
  // internal wires
  logic is_taken;
  logic [31:0] target;
  // register_addr_i is unused by this combinational predictor (kept for testbench compatibility)
  assign is_taken = fetch_valid_i && (instr_is_jal || instr_is_jalr || instr_is_branch && imm_b_type[31] == 1'd1) || register_addr_i != 32'd0 && 1'd0;
  assign target = 32'(fetch_pc_i + branch_imm);
  assign predict_branch_taken_o = is_taken;
  assign predict_branch_pc_o = target;

endmodule

// include a no-effect use of register_addr_i to avoid unused-input lints in downstream tools
// predicted target: pc + sign-extended immediate (wrapping add)
// outputs
// always provide the computed target address; tests expect the target to be
// available even when the static prediction is 'not taken'
