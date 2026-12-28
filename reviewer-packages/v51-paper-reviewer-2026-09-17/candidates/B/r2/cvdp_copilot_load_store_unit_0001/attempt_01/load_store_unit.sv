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
    unique case (ex_if_type_i)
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
logic pending_req; // set when a new request accepted; causes dmem_req to be asserted next cycle

// Latched request fields
logic        lat_we;
logic [31:0] lat_addr;
logic [3:0]  lat_be;
logic [31:0] lat_wdata;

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
        pending_req <= 1'b0;
        lat_we <= 1'b0;
        lat_addr <= 32'b0;
        lat_be <= 4'b0;
        lat_wdata <= 32'b0;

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

        // Accept a new request from EX stage (only when ready and not misaligned)
        if (ex_ready_r && ex_if_req_i && !misaligned) begin
            // latch fields and mark pending; the actual dmem_req is asserted next cycle
            pending_req <= 1'b1;
            lat_we <= ex_if_we_i;
            lat_addr <= eff_addr;
            lat_be <= eff_be;
            lat_wdata <= ex_if_wdata_i;
            // keep ex_ready_r asserted now; it will be deasserted when request is driven
        end

        // Drive dmem_req next cycle if pending
        if (pending_req) begin
            dmem_req_r <= 1'b1;
            dmem_req_we_r <= lat_we;
            dmem_req_addr_r <= lat_addr;
            dmem_req_be_r <= lat_be;
            dmem_req_wdata_r <= lat_wdata;
            waiting_grant <= 1'b1;
            pending_req <= 1'b0;
            ex_ready_r <= 1'b0; // deassert ready when we actually send the request
        end

        // Observe grant while waiting
        if (waiting_grant && dmem_gnt_i) begin
            grant_seen <= 1'b1;
        end

        // After grant observed, on next cycle clear dmem_req and related signals
        if (grant_seen) begin
            dmem_req_r <= 1'b0;
            dmem_req_we_r <= 1'b0;
            dmem_req_addr_r <= 32'b0;
            dmem_req_be_r <= 4'b0;
            dmem_req_wdata_r <= 32'b0;
            waiting_grant <= 1'b0;
            grant_seen <= 1'b0;
            // If it was a store, transaction is complete at grant: reassert ready next cycle
            if (lat_we) begin
                ex_ready_r <= 1'b1;
                // clear latched fields
                lat_we <= 1'b0;
                lat_addr <= 32'b0;
                lat_be <= 4'b0;
                lat_wdata <= 32'b0;
            end else begin
                // load: wait for rvalid from memory
                waiting_rvalid <= 1'b1;
            end
        end

        // Observe rvalid while waiting
        if (waiting_rvalid && dmem_rvalid_i) begin
            rvalid_seen <= 1'b1;
            rsp_latched <= dmem_rsp_rdata_i;
        end

        // After rvalid observed, provide wb response next cycle and reassert ready
        if (rvalid_seen) begin
            wb_rvalid_r <= 1'b1;
            wb_rdata_r <= rsp_latched;
            ex_ready_r <= 1'b1;
            waiting_rvalid <= 1'b0;
            rvalid_seen <= 1'b0;
            // clear latched fields
            lat_we <= 1'b0;
            lat_addr <= 32'b0;
            lat_be <= 4'b0;
            lat_wdata <= 32'b0;
        end

        // If not in any transaction, ensure outputs remain zero (they are driven by *_r regs)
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
