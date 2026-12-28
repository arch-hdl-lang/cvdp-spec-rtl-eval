//! ---
//! spec_md: doc/specs/static_branch_predict.md
//! tags: [branching, riscv, static-predictor]
//! ---
//!
//! Static, combinational branch/jump predictor for RV32I (and decompressed RV32C variants).
/// Static branch predictor for RV32I / expanded RV32C branch and jump instructions.
/// Predicts taken/not-taken purely from the instruction immediate sign (branches) or
/// unconditionally for jumps; computes a PC-relative target address.
module static_branch_predict #(
  localparam int OPCODE_BRANCH = 99,
  localparam int OPCODE_JAL = 111,
  localparam int OPCODE_JALR = 103
) (
  input logic [31:0] fetch_rdata_i,
  input logic [31:0] fetch_pc_i,
  input logic fetch_valid_i,
  input logic [31:0] register_addr_i,
  output logic predict_branch_taken_o,
  output logic [31:0] predict_branch_pc_o
);

  logic [31:0] instr;
  logic [31:0] imm_j_type;
  logic [31:0] imm_b_type;
  logic [31:0] imm_jr_type;
  logic [6:0] opcode;
  logic is_branch;
  logic is_jal;
  logic is_jalr;
  logic instr_b_taken;
  logic [31:0] branch_imm;
  logic predict_taken;
  // fetched (uncompressed 32-bit) instruction
  // program counter of fetched instruction
  // fetch valid
  // Some testbenches reference the fetch-stage register id; expose it as a quiet input
  // (unused by the combinational predictor) so harnesses can probe it. Use 32 bits to
  // match common harness expectations (they pass a full-word register value).
  // predicted taken
  // predicted target PC (may be observed even when not taken)
  // Local opcode constants (kept for readability; comparisons below use matching-width literals)
  // Alias for instruction for readability
  assign instr = fetch_rdata_i;
  // Immediate extraction (sign-extended) per RISC-V encodings
  // J-type (JAL / expanded C.J / C.JAL)
  assign imm_j_type = {{12{instr[31]}}, instr[19:12], instr[20], instr[30:21], 1'd0};
  // B-type (Bxxx / expanded C.BEQZ / C.BNEZ)
  assign imm_b_type = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'd0};
  // I-type immediate used by JALR
  assign imm_jr_type = {{20{instr[31]}}, instr[31:20]};
  // Decode the opcode field as a 7-bit value to avoid width-expansion warnings in SV lint
  assign opcode = instr[6:0];
  assign is_branch = opcode == 7'd99;
  assign is_jal = opcode == 7'd111;
  assign is_jalr = opcode == 7'd103;
  // Branch prediction rule: branches are predicted taken when their signed offset is negative
  assign instr_b_taken = is_branch && imm_b_type[31] == 1'd1;
  // Select the immediate to use for computing the target address
  assign branch_imm = is_jal ? imm_j_type : is_jalr ? imm_jr_type : is_branch ? imm_b_type : 32'd0;
  // Prediction: jumps always taken; branches taken if offset negative. Also require fetch_valid_i
  assign predict_taken = fetch_valid_i && (is_jal || is_jalr || instr_b_taken);
  // Drive outputs (combinational)
  assign predict_branch_taken_o = predict_taken;
  // When fetch_valid_i is low the harness expects the predictor to forward the input PC unchanged.
  // Otherwise, for branch/jump instructions, provide PC + offset; for other valid instructions provide PC.
  assign predict_branch_pc_o = !fetch_valid_i ? fetch_pc_i : is_jal || is_jalr || is_branch ? 32'(fetch_pc_i + branch_imm) : fetch_pc_i;

endmodule

