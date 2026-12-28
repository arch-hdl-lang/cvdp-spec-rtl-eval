// load_store_unit.sv
// Simple Load Store Unit per spec
module load_store_unit(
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

// Combinational effective address and byte-enable calculation
logic [31:0] eff_addr;
logic [1:0]  eff_addr_lsb;
logic [3:0]  eff_be;
logic        misaligned;

assign eff_addr = ex_if_addr_base_i + ex_if_addr_offset_i;
assign eff_addr_lsb = eff_addr[1:0];

always_comb begin
    eff_be = 4'b0000;
    misaligned = 1'b0;
    case (ex_if_type_i)
        2'b00: begin // byte
            case (eff_addr_lsb)
                2'b00: eff_be = 4'b0001;
                2'b01: eff_be = 4'b0010;
                2'b10: eff_be = 4'b0100;
                2'b11: eff_be = 4'b1000;
            endcase
        end
        2'b01: begin // halfword (2 bytes), must be aligned to 2
            if (eff_addr_lsb == 2'b00) eff_be = 4'b0011;
            else if (eff_addr_lsb == 2'b10) eff_be = 4'b1100;
            else misaligned = 1'b1;
        end
        2'b10: begin // word, must be aligned to 4
            if (eff_addr_lsb == 2'b00) eff_be = 4'b1111;
            else misaligned = 1'b1;
        end
        default: misaligned = 1'b1;
    endcase
end

// Internal registers and state
logic ex_ready_r;

// FSM states to implement the required one-cycle acceptance latency
localparam IDLE = 2'd0;
localparam PENDING = 2'd1; // accepted by EX, will issue request next cycle
localparam REQ = 2'd2;     // request issued, waiting for grant
localparam WAIT_RV = 2'd3; // load granted, waiting for rvalid
logic [1:0] state_r;

// Pending/latched request fields (captured when EX issues request)
logic        pending_we;
logic [31:0] pending_addr;
logic [3:0]  pending_be;
logic [31:0] pending_wdata;

// dmem outputs registers
logic dmem_req_r;
logic dmem_req_we_r;
logic [31:0] dmem_req_addr_r;
logic [3:0]  dmem_req_be_r;
logic [31:0] dmem_req_wdata_r;

// Grant/response tracking
logic waiting_grant; // dmem_req asserted and waiting for gnt
logic grant_seen;    // dmem_gnt observed (will cause clearing of req next cycle)
logic waiting_rvalid; // for loads: after grant, waiting for rvalid
logic rvalid_seen;   // dmem_rvalid observed (will cause wb next cycle)
logic [31:0] rsp_latched;

// Output registers for writeback
logic [31:0] wb_rdata_r;
logic        wb_rvalid_r;

// Reset and sequential logic
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        // reset all
        ex_ready_r <= 1'b1;
        state_r <= IDLE;

        pending_we <= 1'b0;
        pending_addr <= 32'b0;
        pending_be <= 4'b0;
        pending_wdata <= 32'b0;

        dmem_req_r <= 1'b0;
        dmem_req_we_r <= 1'b0;
        dmem_req_addr_r <= 32'b0;
        dmem_req_be_r <= 4'b0;
        dmem_req_wdata_r <= 32'b0;

        waiting_grant <= 1'b0;
        grant_seen <= 1'b0;
        waiting_rvalid <= 1'b0;
        rvalid_seen <= 1'b0;
        rsp_latched <= 32'b0;

        wb_rdata_r <= 32'b0;
        wb_rvalid_r <= 1'b0;

    end else begin
        // default: one-cycle pulses cleared unless re-asserted
        wb_rvalid_r <= 1'b0;

        // Default: clear transient signals unless set by state handlers below
        grant_seen <= 1'b0;

        case (state_r)
            IDLE: begin
                // ready to accept new request
                ex_ready_r <= 1'b1;
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'b0;
                dmem_req_be_r <= 4'b0;
                dmem_req_wdata_r <= 32'b0;
                waiting_grant <= 1'b0;

                if (ex_if_req_i && !misaligned) begin
                    // capture pending request; remain ready for one cycle (spec requires 1-cycle latency)
                    pending_we <= ex_if_we_i;
                    pending_addr <= eff_addr;
                    pending_be <= eff_be;
                    pending_wdata <= ex_if_wdata_i;
                    state_r <= PENDING;
                end
            end

            PENDING: begin
                // Issue request to dmem this cycle, and deassert ready (one-cycle latency satisfied)
                dmem_req_r <= 1'b1;
                dmem_req_we_r <= pending_we;
                dmem_req_addr_r <= pending_addr;
                dmem_req_be_r <= pending_be;
                dmem_req_wdata_r <= pending_wdata;
                waiting_grant <= 1'b1;
                ex_ready_r <= 1'b0;

                // If memory granted in same cycle, record it so clearing occurs next cycle
                if (dmem_gnt_i) begin
                    grant_seen <= 1'b1;
                end
                state_r <= REQ;
            end

            REQ: begin
                // Keep request outputs stable while waiting for grant
                dmem_req_r <= dmem_req_r; // keep previous value
                dmem_req_we_r <= dmem_req_we_r;
                dmem_req_addr_r <= dmem_req_addr_r;
                dmem_req_be_r <= dmem_req_be_r;
                dmem_req_wdata_r <= dmem_req_wdata_r;

                // Observe grant
                if (waiting_grant && dmem_gnt_i) begin
                    grant_seen <= 1'b1;
                end

                if (grant_seen) begin
                    // Clear request outputs next cycle (per spec)
                    dmem_req_r <= 1'b0;
                    dmem_req_we_r <= 1'b0;
                    dmem_req_addr_r <= 32'b0;
                    dmem_req_be_r <= 4'b0;
                    dmem_req_wdata_r <= 32'b0;
                    waiting_grant <= 1'b0;

                    if (pending_we) begin
                        // store completed at grant
                        ex_ready_r <= 1'b1;
                        pending_we <= 1'b0;
                        state_r <= IDLE;
                    end else begin
                        // for load, wait for rvalid
                        waiting_rvalid <= 1'b1;
                        state_r <= WAIT_RV;
                    end
                end
            end

            WAIT_RV: begin
                // Observe rvalid and latch response
                if (waiting_rvalid && dmem_rvalid_i) begin
                    rvalid_seen <= 1'b1;
                    rsp_latched <= dmem_rsp_rdata_i;
                end
                if (rvalid_seen) begin
                    wb_rvalid_r <= 1'b1;
                    wb_rdata_r <= rsp_latched;
                    ex_ready_r <= 1'b1;
                    waiting_rvalid <= 1'b0;
                    rvalid_seen <= 1'b0;
                    pending_we <= 1'b0;
                    state_r <= IDLE;
                end
            end
        endcase

    end
end

// Tie outputs to registers
assign ex_if_ready_o = ex_ready_r;
assign dmem_req_o = dmem_req_r;
assign dmem_req_we_o = dmem_req_we_r;
assign dmem_req_addr_o = dmem_req_addr_r;
assign dmem_req_be_o = dmem_req_be_r;
assign dmem_req_wdata_o = dmem_req_wdata_r;
assign wb_if_rdata_o = wb_rdata_r;
assign wb_if_rvalid_o = wb_rvalid_r;

endmodule
