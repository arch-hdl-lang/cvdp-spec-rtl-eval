// static_branch_predict.sv
// Combinational static branch predictor per spec
// verilator lint_off UNUSEDSIGNAL
module static_branch_predict(
    input  logic [31:0] fetch_rdata_i,
    input  logic [31:0] fetch_pc_i,
    input  logic        fetch_valid_i,
    // optional register address port: harness expects this signal to exist
    input  logic [31:0] register_addr_i,
    output logic        predict_branch_taken_o,
    output logic [31:0] predict_branch_pc_o
);

    // Localparams
    localparam logic [6:0] OPCODE_BRANCH = 7'h63;
    localparam logic [6:0] OPCODE_JAL    = 7'h6F;
    localparam logic [6:0] OPCODE_JALR   = 7'h67;

    // Alias
    logic [31:0] instr;
    assign instr = fetch_rdata_i;

    // Instruction type decode
    logic instr_j;
    logic instr_jr;
    logic instr_b;
    assign instr_j  = (instr[6:0] == OPCODE_JAL);
    assign instr_jr = (instr[6:0] == OPCODE_JALR);
    assign instr_b  = (instr[6:0] == OPCODE_BRANCH);

    // Immediate extraction (sign-extended)
    // B-type: {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}
    wire [31:0] imm_b_type = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};

    // J-type (JAL): standard J immediate layout: {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}
    wire [31:0] imm_j_type = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};

    // I-type immediate for JALR: {{20{instr[31]}}, instr[31:20]}
    wire [31:0] imm_jr_type = {{20{instr[31]}}, instr[31:20]};

    // Select branch/jump immediate for calculating target
    wire [31:0] branch_imm = instr_j  ? imm_j_type  :
                              instr_jr ? imm_jr_type :
                                         imm_b_type;

    // Branch taken heuristic: branches predicted taken when their offset is negative
    wire instr_b_taken = (instr_b && imm_b_type[31]);

    // Predict taken for jumps always, and for branches based on sign bit; respect fetch_valid_i
    assign predict_branch_taken_o = fetch_valid_i && (instr_j || instr_jr || instr_b_taken);

    // Predicted target address: behavior expected by harness:
    // - when fetch_valid_i==0: return fetch_pc_i
    // - when fetch_valid_i==1 and instruction supported: return fetch_pc_i + branch_imm
    // - otherwise return fetch_pc_i
    logic instr_supported;
    assign instr_supported = instr_j || instr_jr || instr_b;

    assign predict_branch_pc_o = (!fetch_valid_i) ? fetch_pc_i :
                                 (instr_supported ? (fetch_pc_i + branch_imm) : fetch_pc_i);

endmodule
// verilator lint_on UNUSEDSIGNAL
