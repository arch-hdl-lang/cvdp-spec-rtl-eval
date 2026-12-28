/// static_branch_predict.arch
/// Combinational static branch predictor for RV32I-like branch/jump encodings.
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
  logic [31:0] _reg32_ref;
  logic instr_j;
  logic instr_jr;
  logic instr_b;
  logic [20:0] imm_j_bits;
  logic signed [31:0] imm_j_type_s;
  logic [31:0] imm_j_type;
  logic [11:0] imm_i_bits;
  logic signed [31:0] imm_i_type_s;
  logic [31:0] imm_i_type;
  logic [12:0] imm_b_bits;
  logic signed [31:0] imm_b_type_s;
  logic [31:0] imm_b_type;
  logic [31:0] branch_imm;
  logic instr_b_taken;
  // auxiliary input expected by the testbench (unused here)
  // previous attempt used a 5-bit port which caused cocotb to overflow when the
  // testbench drove a full 32-bit register value. Make this 32-bit to match the
  // harness drive width.
  // Local opcode constants
  // Instruction alias
  assign instr = fetch_rdata_i;
  assign opcode = instr[6:0];
  // reference register_addr_i to avoid unused-port warnings in downstream tools
  assign _reg32_ref = register_addr_i;
  // Instruction type predicates
  assign instr_j = opcode == OPCODE_JAL;
  // JAL (J-type)
  assign instr_jr = opcode == OPCODE_JALR;
  // JALR (I-type immediate)
  assign instr_b = opcode == OPCODE_BRANCH;
  // B-type (branch)
  // J-type immediate (imm[20|10:1|11|19:12|0]) → 21 bits then sign-extend to 32
  assign imm_j_bits = {instr[31], instr[19:12], instr[20], instr[30:21], 1'd0};
  assign imm_j_type_s = $signed({{(32-21){imm_j_bits[21-1]}}, imm_j_bits});
  assign imm_j_type = $unsigned(imm_j_type_s);
  // I-type immediate for JALR (instr[31:20]) 12-bit sign-extend
  assign imm_i_bits = instr[31:20];
  assign imm_i_type_s = $signed({{(32-12){imm_i_bits[12-1]}}, imm_i_bits});
  assign imm_i_type = $unsigned(imm_i_type_s);
  // B-type immediate (imm[12|10:5|4:1|11|0]) → 13 bits then sign-extend to 32
  assign imm_b_bits = {instr[31], instr[7], instr[30:25], instr[11:8], 1'd0};
  assign imm_b_type_s = $signed({{(32-13){imm_b_bits[13-1]}}, imm_b_bits});
  assign imm_b_type = $unsigned(imm_b_type_s);
  // Select branch/jump immediate based on decoded opcode
  assign branch_imm = instr_j ? imm_j_type : instr_jr ? imm_i_type : instr_b ? imm_b_type : 0;
  // For branch instructions, static prediction: taken when offset sign is negative
  // imm_b_type_s[31] is the sign bit of the sign-extended immediate
  assign instr_b_taken = imm_b_type_s[31];
  // Prediction outputs: jumps always predicted taken; conditional branches predicted
  // taken when their sign-extended immediate is negative. Also require fetch_valid_i.
  assign predict_branch_taken_o = fetch_valid_i & (instr_j | instr_jr | (instr_b & instr_b_taken));
  // Predicted PC: pc + sign-extended immediate (wrapping add keeps 32-bit width)
  // include _reg32_ref in a harmless expression to avoid unused-port warnings
  assign predict_branch_pc_o = (32 > (32 > 1 ? 32 : 1) ? 32 : (32 > 1 ? 32 : 1))'((32'(fetch_pc_i + branch_imm)) + (32 > 1 ? 32 : 1)'(_reg32_ref * 0));

endmodule

