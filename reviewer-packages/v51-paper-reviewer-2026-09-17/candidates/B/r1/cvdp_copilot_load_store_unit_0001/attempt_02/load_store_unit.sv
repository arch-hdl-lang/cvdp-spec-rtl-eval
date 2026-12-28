module load_store_unit (
    input  logic        clk,
    input  logic        rst_n,

    // Data-Cache Interface
    output logic        dmem_req_o,
    input  logic        dmem_gnt_i,
    output logic [31:0] dmem_req_addr_o,
    output logic        dmem_req_we_o,
    output logic [3:0]  dmem_req_be_o,
    output logic [31:0] dmem_req_wdata_o,
    input  logic        dmem_rvalid_i,
    input  logic [31:0] dmem_rsp_rdata_i,

    // Execution Stage Interface
    input  logic        ex_if_req_i,
    input  logic        ex_if_we_i,
    input  logic [1:0]  ex_if_type_i,
    input  logic [31:0] ex_if_wdata_i,
    input  logic [31:0] ex_if_addr_base_i,
    input  logic [31:0] ex_if_addr_offset_i,
    output logic        ex_if_ready_o,

    // Writeback Interface
    output logic [31:0] wb_if_rdata_o,
    output logic        wb_if_rvalid_o
);

// State machine
typedef enum logic [1:0] {S_IDLE=2'b00, S_REQ=2'b01, S_WAIT=2'b10, S_RESP=2'b11} state_t;
state_t state;

// Pending request registers
logic        pending_we;
logic [31:0] pending_addr;
logic [3:0]  pending_be;
logic [31:0] pending_wdata;

// Output registers
logic ex_ready_r;
logic wb_rvalid_r;
logic [31:0] wb_rdata_r;
logic dmem_req_r;
logic dmem_req_we_r;
logic [31:0] dmem_req_addr_r;
logic [3:0]  dmem_req_be_r;
logic [31:0] dmem_req_wdata_r;

// Combinational effective address and alignment/be calculation
logic [31:0] eff_addr;
logic [1:0]  addr_lsb;
logic        type_ok;
logic        aligned_ok;
logic [3:0]  be_calc;
logic [31:0] wdata_shifted;

assign eff_addr = ex_if_addr_base_i + ex_if_addr_offset_i;
assign addr_lsb = eff_addr[1:0];

// Determine type validity and alignment
always_comb begin
    type_ok = 1'b1;
    aligned_ok = 1'b0;
    be_calc = 4'b0000;
    wdata_shifted = 32'h0;

    case (ex_if_type_i)
        2'b00: begin // byte
            aligned_ok = 1'b1; // any alignment
            be_calc = 4'b0001 << addr_lsb;
            wdata_shifted = ex_if_wdata_i << (addr_lsb * 8);
        end
        2'b01: begin // halfword
            // allowed lsb 00 or 10
            if (addr_lsb == 2'b00) begin
                aligned_ok = 1'b1;
                be_calc = 4'b0011;
                wdata_shifted = ex_if_wdata_i << 0;
            end else if (addr_lsb == 2'b10) begin
                aligned_ok = 1'b1;
                be_calc = 4'b1100;
                wdata_shifted = ex_if_wdata_i << 16;
            end else begin
                aligned_ok = 1'b0;
            end
        end
        2'b10: begin // word
            if (addr_lsb == 2'b00) begin
                aligned_ok = 1'b1;
                be_calc = 4'b1111;
                wdata_shifted = ex_if_wdata_i;
            end else begin
                aligned_ok = 1'b0;
            end
        end
        default: begin
            type_ok = 1'b0;
            aligned_ok = 1'b0;
        end
    endcase
end

// Accept request condition (combinational)
logic accept_req;
assign accept_req = ex_if_req_i && ex_ready_r && type_ok && aligned_ok;

// State transition (synchronous with async reset)
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        state <= S_IDLE;
        ex_ready_r <= 1'b1;
        wb_rvalid_r <= 1'b0;
        wb_rdata_r <= 32'h0;
        dmem_req_r <= 1'b0;
        dmem_req_we_r <= 1'b0;
        dmem_req_addr_r <= 32'h0;
        dmem_req_be_r <= 4'h0;
        dmem_req_wdata_r <= 32'h0;
        pending_we <= 1'b0;
        pending_addr <= 32'h0;
        pending_be <= 4'h0;
        pending_wdata <= 32'h0;
    end else begin
        // default next values
        wb_rvalid_r <= 1'b0; // single-cycle pulse when asserted

        case (state)
            S_IDLE: begin
                if (accept_req) begin
                    // capture request, move to request state
                    pending_we <= ex_if_we_i;
                    pending_addr <= eff_addr;
                    pending_be <= be_calc;
                    pending_wdata <= wdata_shifted;
                    state <= S_REQ;
                    // On entering S_REQ outputs will be asserted. per-spec the
                    // LSU deasserts ex_if_ready one cycle after accepting the
                    // request, so keep ex_ready asserted this cycle and
                    // deassert in the next (S_REQ) cycle.
                    // ex_ready_r remains 1 here.
                end else begin
                    ex_ready_r <= 1'b1;
                    state <= S_IDLE;
                end

                // clear dmem req outputs
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'h0;
                dmem_req_be_r <= 4'h0;
                dmem_req_wdata_r <= 32'h0;
            end

            S_REQ: begin
                // assert dmem request
                dmem_req_r <= 1'b1;
                dmem_req_we_r <= pending_we;
                dmem_req_addr_r <= pending_addr;
                dmem_req_be_r <= pending_be;
                dmem_req_wdata_r <= pending_wdata;

                // Deassert ex_if_ready one cycle after the EX request was
                // accepted (i.e. when in S_REQ).
                ex_ready_r <= 1'b0;

                // If granted
                if (dmem_gnt_i) begin
                    // deassert dmem_req on next cycle by leaving S_REQ
                    if (pending_we) begin
                        // store: transaction completes on grant
                        state <= S_IDLE; // go back to idle; ex_ready will be asserted in IDLE
                        // dmem_req outputs will be cleared in IDLE
                        // ex_ready_r will be set to 1 in IDLE branch
                    end else begin
                        // load: wait for read data
                        state <= S_WAIT;
                        // keep ex_ready deasserted until rvalid handled
                    end
                end else begin
                    state <= S_REQ; // stay and keep request asserted
                end
            end

            S_WAIT: begin
                // after grant, dmem_req should be deasserted (we cleared in transitions)
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'h0;
                dmem_req_be_r <= 4'h0;
                dmem_req_wdata_r <= 32'h0;

                // wait for data valid
                if (dmem_rvalid_i) begin
                    // capture read data and present it to WB next cycle
                    wb_rdata_r <= dmem_rsp_rdata_i;
                    // next cycle assert wb_rvalid and set ex_ready
                    state <= S_RESP;
                    // ex_ready will be set in S_RESP (one-cycle latency)
                end else begin
                    state <= S_WAIT;
                end
            end

            S_RESP: begin
                // assert wb rvalid for one cycle and re-assert ex_ready
                wb_rvalid_r <= 1'b1;
                ex_ready_r <= 1'b1;
                // clear any dmem req outputs
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'h0;
                dmem_req_be_r <= 4'h0;
                dmem_req_wdata_r <= 32'h0;
                // after responding, go back to IDLE
                state <= S_IDLE;
            end

            default: begin
                state <= S_IDLE;
                ex_ready_r <= 1'b1;
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'h0;
                dmem_req_be_r <= 4'h0;
                dmem_req_wdata_r <= 32'h0;
                wb_rvalid_r <= 1'b0;
                wb_rdata_r <= 32'h0;
            end
        endcase
    end
end

// Output assignments
assign dmem_req_o = dmem_req_r;
assign dmem_req_we_o = dmem_req_we_r;
assign dmem_req_addr_o = dmem_req_addr_r;
assign dmem_req_be_o = dmem_req_be_r;
assign dmem_req_wdata_o = dmem_req_wdata_r;
assign ex_if_ready_o = ex_ready_r;
assign wb_if_rvalid_o = wb_rvalid_r;
assign wb_if_rdata_o = wb_rdata_r;

endmodule
