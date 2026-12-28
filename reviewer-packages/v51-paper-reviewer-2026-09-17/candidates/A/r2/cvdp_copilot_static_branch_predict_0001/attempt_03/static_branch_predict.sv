//! ---
//! spec_md: doc/specs/static_branch_predict.md
//! tags: [branch, jump, riscv, predictor]
//! ---
//!
//! Static combinational branch/jump predictor for RV32I/RV32C (compressed instructions
//! are provided in their 32-bit uncompressed equivalent). Predicts taken when
//! a jump (JAL/JALR/C.J/C.JAL) or when a conditional branch has a negative offset.
/// Static branch/jump predictor (combinational).
///
/// Inputs: fetch_rdata_i (32-bit instruction), fetch_pc_i (current PC), fetch_valid_i.
/// Outputs: predict_branch_taken_o, predict_branch_pc_o (pc + sign-extended imm)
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
  logic instr_j;
  logic instr_jr;
  logic instr_b;
  logic [31:0] imm_j_type;
  logic [31:0] imm_b_type;
  logic [31:0] imm_i_type;
  logic [31:0] branch_imm;
  logic instr_b_taken;
  logic predicted_taken;
  // Extra input observed by the testbench; unused by the combinational predictor
  //! Local opcode constants (typed to avoid width-expansion warnings)
  // Alias for instruction
  assign instr = fetch_rdata_i;
  assign opcode = instr[6:0];
  // Instruction class detection (uncompressed or uncompressed-equivalent)
  assign instr_j = opcode == OPCODE_JAL;
  assign instr_jr = opcode == OPCODE_JALR;
  // JALR/I-type immediate
  assign instr_b = opcode == OPCODE_BRANCH;
  // Immediate extraction and sign-extension per RISC-V encoding
  // J-type: { imm[20], imm[10:1], imm[11], imm[19:12], 1'b0 }
  assign imm_j_type = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'd0};
  // B-type: { imm[12], imm[10:5], imm[4:1], imm[11], 1'b0 }
  // sign-extend from bit imm[12] (instr[31])
  assign imm_b_type = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'd0};
  // I-type (JALR) immediate: instr[31:20] sign-extended
  assign imm_i_type = {{20{instr[31]}}, instr[31:20]};
  // Select the immediate according to the detected instruction class
  assign branch_imm = instr_j ? imm_j_type : instr_jr ? imm_i_type : instr_b ? imm_b_type : 0;
  // Branch taken heuristic: jumps always taken; conditional branches taken when offset is negative
  assign instr_b_taken = instr_b && imm_b_type[31];
  assign predicted_taken = fetch_valid_i && (instr_j || instr_jr || instr_b_taken);
  // Outputs (combinational)
  assign predict_branch_taken_o = predicted_taken;
  assign predict_branch_pc_o = 32'(fetch_pc_i + branch_imm);

endmodule

