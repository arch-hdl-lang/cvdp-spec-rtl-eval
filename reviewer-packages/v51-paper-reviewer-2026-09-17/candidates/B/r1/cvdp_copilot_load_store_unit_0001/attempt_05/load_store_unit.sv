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

// Internal state and registers (simpler flag-based control)
logic        pending_we;

// Output and control registers
logic ex_ready_r;
logic wb_rvalid_r;
logic [31:0] wb_rdata_r;
logic dmem_req_r;
logic dmem_req_we_r;
logic [31:0] dmem_req_addr_r;
logic [3:0]  dmem_req_be_r;
logic [31:0] dmem_req_wdata_r;

// control flags
logic req_active;       // we've driven a request (dmem_req asserted)
logic first_cycle;      // the cycle immediately after accepting request
logic grant_seen;       // dmem_gnt observed this cycle (handle deassert next cycle)
logic resp_pending;     // dmem_rvalid observed, response will be presented next cycle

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

// Synchronous control following the spec timing
always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        // reset all state and outputs
        ex_ready_r <= 1'b1;
        wb_rvalid_r <= 1'b0;
        wb_rdata_r <= 32'h0;
        dmem_req_r <= 1'b0;
        dmem_req_we_r <= 1'b0;
        dmem_req_addr_r <= 32'h0;
        dmem_req_be_r <= 4'h0;
        dmem_req_wdata_r <= 32'h0;
        pending_we <= 1'b0;
        req_active <= 1'b0;
        first_cycle <= 1'b0;
        grant_seen <= 1'b0;
        resp_pending <= 1'b0;
    end else begin
        // default pulse behavior
        wb_rvalid_r <= 1'b0;

        // handle acceptance of a new request (must be done before other
        // actions so request is driven in this same clock edge as the
        // acceptance, per-spec "updated at the next positive edge" meaning
        // the capturing edge)
        if (accept_req) begin
            // capture request and drive memory request signals now
            pending_we <= ex_if_we_i;

            dmem_req_r <= 1'b1;
            dmem_req_we_r <= ex_if_we_i;
            dmem_req_addr_r <= eff_addr;
            dmem_req_be_r <= be_calc;
            dmem_req_wdata_r <= wdata_shifted;

            req_active <= 1'b1;
            first_cycle <= 1'b1; // next cycle we'll deassert ex_ready
            // ex_ready_r remains asserted for this cycle; will be cleared
            // on the next cycle (one-cycle latency)
        end else begin
            // if not accepting new request, keep pending fields unless
            // overwritten by other transitions below
        end

        // If a request is active, handle grant and response flows
        if (req_active) begin
            if (first_cycle) begin
                // one-cycle latency to deassert ready after acceptance
                ex_ready_r <= 1'b0;
                first_cycle <= 1'b0;
            end

            // Observe grant from memory
            if (dmem_gnt_i) begin
                // mark that grant was seen; actual deassert of dmem_req and
                // progression happen on next clock (per-spec)
                grant_seen <= 1'b1;
            end

            // If a grant was seen in previous cycle, deassert request now
                if (grant_seen) begin
                // Deassert the request signals at this edge
                dmem_req_r <= 1'b0;
                dmem_req_we_r <= 1'b0;
                dmem_req_addr_r <= 32'h0;
                dmem_req_be_r <= 4'h0;
                dmem_req_wdata_r <= 32'h0;

                grant_seen <= 1'b0;

                if (pending_we) begin
                    // store completes on grant: ready is reasserted one
                    // cycle after completion (i.e., now)
                    pending_we <= 1'b0;
                    req_active <= 1'b0;
                    ex_ready_r <= 1'b1;
                end else begin
                    // load: after grant we wait for rvalid from memory
                    // keep req_active cleared (request deasserted)
                    req_active <= 1'b0;
                    // remain not ready until response completes
                end
            end
        end else begin
            // when no request active and not accepting, ensure request outputs
            // are low (they may have been cleared above)
            dmem_req_r <= 1'b0;
            dmem_req_we_r <= 1'b0;
            dmem_req_addr_r <= 32'h0;
            dmem_req_be_r <= 4'h0;
            dmem_req_wdata_r <= 32'h0;
        end

        // Handle load response from memory
        if (dmem_rvalid_i) begin
            // capture response and present wb on next cycle
            wb_rdata_r <= dmem_rsp_rdata_i;
            resp_pending <= 1'b1;
        end

        if (resp_pending) begin
            // present response to writeback and become ready one cycle
            // after memory response
            wb_rvalid_r <= 1'b1;
            ex_ready_r <= 1'b1;
            resp_pending <= 1'b0;
        end
    end
end

// Output assignments: make outputs purely registered so they update at clock edge
assign dmem_req_o = dmem_req_r;
assign dmem_req_we_o = dmem_req_we_r;
assign dmem_req_addr_o = dmem_req_addr_r;
assign dmem_req_be_o = dmem_req_be_r;
assign dmem_req_wdata_o = dmem_req_wdata_r;
assign ex_if_ready_o = ex_ready_r;
assign wb_if_rvalid_o = wb_rvalid_r;
assign wb_if_rdata_o = wb_rdata_r;

endmodule
