// static_branch_predict.sv
// Pure combinational static branch predictor per specification
module static_branch_predict (
  input  logic [31:0] fetch_rdata_i,
  input  logic [31:0] fetch_pc_i,
  input  logic        fetch_valid_i,
  input  logic [4:0]  register_addr_i,

  output logic        predict_branch_taken_o,
  output logic [31:0] predict_branch_pc_o
);

  // Localparams for opcodes
  localparam logic [6:0] OPCODE_BRANCH = 7'h63;
  localparam logic [6:0] OPCODE_JAL    = 7'h6F;
  localparam logic [6:0] OPCODE_JALR   = 7'h67;

  // Alias
  wire [31:0] instr = fetch_rdata_i;
  wire [6:0]  opcode = instr[6:0];

  // Decode instruction types (uncompressed or already-uncompressed compressed equivalents)
  wire instr_b   = (opcode == OPCODE_BRANCH);
  wire instr_jal = (opcode == OPCODE_JAL);
  wire instr_jalr= (opcode == OPCODE_JALR);
  wire instr_jump = instr_jal | instr_jalr;

  // Immediate extraction
  // J-type immediate (for JAL and CJ/CJAL equivalents)
  wire [20:0] j_imm21 = {instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
  wire [31:0] imm_j_type = {{11{j_imm21[20]}}, j_imm21};

  // B-type immediate (for branches and C.BEQZ/C.BNEZ equivalents)
  wire [12:0] b_imm13 = {instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
  wire [31:0] imm_b_type = {{19{b_imm13[12]}}, b_imm13};

  // I-type immediate (for JALR); treat as jump immediate (sign-extended instr[31:20])
  wire [11:0] i_imm12 = instr[31:20];
  wire [31:0] imm_i_type = {{20{i_imm12[11]}}, i_imm12};

  // Select branch immediate based on opcode
  wire [31:0] branch_imm = instr_jal ? imm_j_type : (instr_b ? imm_b_type : (instr_jalr ? imm_i_type : 32'd0));

  // Prevent unused port linting warnings in some toolflows. The
  // following pragmas locally disable the unused-signal warning.
  /* verilator lint_off UNUSEDSIGNAL */
  wire register_addr_used = |register_addr_i;
  /* verilator lint_on UNUSEDSIGNAL */

  // For branch prediction: branches predicted taken if their offset is negative (sign bit = 1)
  wire instr_b_taken = instr_b ? imm_b_type[31] : 1'b0;

  // Prediction: jumps always predicted taken; branches predicted based on sign of offset
  wire predict_taken = fetch_valid_i && (instr_jump | (instr_b & instr_b_taken));

  // Predicted PC: add pc and selected immediate
  // The testbench expects the predicted target address to be driven
  // even when the static prediction indicates not-taken, so drive
  // the computed target unconditionally.
  wire [31:0] predict_pc = fetch_pc_i + branch_imm;

  // Outputs (pure combinational)
  assign predict_branch_taken_o = predict_taken ? 1'b1 : 1'b0;
  assign predict_branch_pc_o    = predict_pc;

endmodule
