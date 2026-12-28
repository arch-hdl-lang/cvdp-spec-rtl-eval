//! ---
//! spec_md: doc/specs/static_branch_predict.md
//! tags: [branch, jump, riscv, predictor]
//! refs:
//!   - "RISC-V ISA Spec"
//! ---
//!
//! Static, purely-combinational branch/jump predictor for RV32I/RV32C (inputs are 32-bit
//! uncompressed encodings). Predicts taken for JAL/JALR (and compressed equivalents);
//! predicts a conditional branch taken iff its sign-extended offset is negative.
/// Static branch/jump predictor (combinational)
///
/// Inputs: fetch_rdata_i (32-bit instruction), fetch_pc_i (current PC), fetch_valid_i.
/// Outputs: predict_branch_taken_o, predict_branch_pc_o (pc + sign-extended imm)
module static_branch_predict #(
  localparam int OPCODE_BRANCH = 99,
  localparam int OPCODE_JAL = 111,
  localparam int OPCODE_JALR = 103
) (
  input logic [31:0] fetch_rdata_i,
  input logic [31:0] fetch_pc_i,
  input logic [0:0] fetch_valid_i,
  input logic [31:0] register_addr_i,
  output logic [0:0] predict_branch_taken_o,
  output logic [31:0] predict_branch_pc_o
);

  logic [31:0] instr;
  logic [31:0] opcode;
  logic [2:0] func3;
  logic is_branch;
  logic is_jal;
  logic is_jalr;
  logic [12:0] imm_b_raw;
  logic [31:0] imm_b_type;
  logic [20:0] imm_j_raw;
  logic [31:0] imm_j_type;
  logic [11:0] imm_i_raw;
  logic [31:0] imm_i_type;
  logic [31:0] branch_imm;
  logic branch_offset_negative;
  logic predict_taken_internal;
  logic [31:0] target_pc;
  // Provided by testbench: register address (compressed decoders use this); unused here.
  // Expand width to avoid runtime overflow from testbench stimulus.
  // Opcode localparams
  // Alias for instruction
  assign instr = fetch_rdata_i;
  assign opcode = 32'($unsigned(instr[6:0]));
  assign func3 = instr[14:12];
  // Decode instruction classes
  assign is_branch = opcode == 32'($unsigned(OPCODE_BRANCH));
  assign is_jal = opcode == 32'($unsigned(OPCODE_JAL));
  assign is_jalr = opcode == 32'($unsigned(OPCODE_JALR));
  // Immediate extraction (typed intermediate widths)
  assign imm_b_raw = {instr[31], instr[7], instr[30:25], instr[11:8], 1'd0};
  assign imm_b_type = $unsigned($signed({{(32-13){imm_b_raw[13-1]}}, imm_b_raw}));
  assign imm_j_raw = {instr[31], instr[19:12], instr[20], instr[30:21], 1'd0};
  assign imm_j_type = $unsigned($signed({{(32-21){imm_j_raw[21-1]}}, imm_j_raw}));
  assign imm_i_raw = instr[31:20];
  assign imm_i_type = $unsigned($signed({{(32-12){imm_i_raw[12-1]}}, imm_i_raw}));
  // Select branch/jump immediate only for supported instruction classes; otherwise zero.
  assign branch_imm = is_jal ? imm_j_type : is_jalr ? imm_i_type : is_branch ? imm_b_type : 0;
  // For branches, taken if offset sign bit is 1. For jumps, always taken.
  assign branch_offset_negative = imm_b_type[31] == 1;
  assign predict_taken_internal = is_jal || is_jalr || is_branch && branch_offset_negative;
  // Final outputs: only assert when fetch_valid_i is set and the instruction is a supported type
  assign predict_branch_taken_o = fetch_valid_i == 1 && predict_taken_internal;
  // Predicted PC: compute target for supported instructions; when fetch is invalid or the
  // instruction is not a supported transfer, return fetch_pc_i (tests expect this behaviour).
  assign target_pc = 32'(fetch_pc_i + branch_imm);
  assign predict_branch_pc_o = fetch_valid_i == 0 ? fetch_pc_i : is_branch || is_jal || is_jalr ? target_pc : fetch_pc_i;

endmodule

