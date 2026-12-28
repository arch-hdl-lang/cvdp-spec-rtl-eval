// load_store_unit.sv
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

  // Execute Stage Interface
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

  // Effective address (combinational)
  logic [31:0] eff_addr;
  assign eff_addr = ex_if_addr_base_i + ex_if_addr_offset_i;

  // Type decoding
  localparam byte_t = 2'b00;
  localparam half_t = 2'b01;
  localparam word_t = 2'b10;

  // Compute byte enable and shifted write data based on type and address LSBs
  logic [1:0] addr_lsb = eff_addr[1:0];
  logic valid_access;
  logic [3:0] be_comb;
  logic [31:0] wdata_shifted;

  always_comb begin
    be_comb = 4'b0000;
    wdata_shifted = 32'b0;
    valid_access = 1'b0;
    unique case (ex_if_type_i)
      byte_t: begin
        valid_access = 1'b1;
        case (addr_lsb)
          2'b00: be_comb = 4'b0001;
          2'b01: be_comb = 4'b0010;
          2'b10: be_comb = 4'b0100;
          2'b11: be_comb = 4'b1000;
        endcase
        // place byte into the correct byte lane
        wdata_shifted = ex_if_wdata_i << (addr_lsb * 8);
      end
      half_t: begin
        // must be aligned to 2 bytes (addr_lsb 00 or 10)
        if (addr_lsb == 2'b00) begin
          valid_access = 1'b1;
          be_comb = 4'b0011; // low two bytes
          wdata_shifted = ex_if_wdata_i << 0;
        end else if (addr_lsb == 2'b10) begin
          valid_access = 1'b1;
          be_comb = 4'b1100; // high two bytes
          wdata_shifted = ex_if_wdata_i << 16;
        end else begin
          valid_access = 1'b0;
        end
      end
      word_t: begin
        // must be aligned to 4 bytes (addr_lsb 00)
        if (addr_lsb == 2'b00) begin
          valid_access = 1'b1;
          be_comb = 4'b1111;
          wdata_shifted = ex_if_wdata_i;
        end else begin
          valid_access = 1'b0;
        end
      end
      default: begin
        valid_access = 1'b0;
      end
    endcase
  end

  // Internal registers and flags
  logic ex_ready_reg;

  logic dmem_req_reg;
  logic dmem_req_we_reg;
  logic [31:0] dmem_req_addr_reg;
  logic [3:0]  dmem_req_be_reg;
  logic [31:0] dmem_req_wdata_reg;

  // pending capture for one-cycle issuance
  logic pending_issue;
  logic [31:0] pending_addr;
  logic [3:0]  pending_be;
  logic [31:0] pending_wdata;
  logic pending_we;

  // flags for handling grant and response
  logic grant_pending; // indicates a grant was seen previous cycle and outputs should be cleared now
  logic rsp_pending;   // indicates a rvalid was seen previous cycle and wb should be asserted now
  logic reassert_next; // indicates ex_if_ready_o should be reasserted this cycle
  logic [31:0] rsp_data_reg;

  // Outputs driven from regs
  assign ex_if_ready_o    = ex_ready_reg;
  assign dmem_req_o       = dmem_req_reg;
  assign dmem_req_addr_o  = dmem_req_addr_reg;
  assign dmem_req_we_o    = dmem_req_we_reg;
  assign dmem_req_be_o    = dmem_req_be_reg;
  assign dmem_req_wdata_o = dmem_req_wdata_reg;

  // wb outputs as regs
  logic wb_if_rvalid_reg;
  logic [31:0] wb_if_rdata_reg;
  assign wb_if_rvalid_o = wb_if_rvalid_reg;
  assign wb_if_rdata_o  = wb_if_rdata_reg;

  // Synchronous logic with asynchronous active-low reset
  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      // reset all state
      ex_ready_reg <= 1'b1;

      dmem_req_reg <= 1'b0;
      dmem_req_we_reg <= 1'b0;
      dmem_req_addr_reg <= 32'b0;
      dmem_req_be_reg <= 4'b0;
      dmem_req_wdata_reg <= 32'b0;

      pending_issue <= 1'b0;
      pending_addr <= 32'b0;
      pending_be <= 4'b0;
      pending_wdata <= 32'b0;
      pending_we <= 1'b0;

      grant_pending <= 1'b0;
      rsp_pending <= 1'b0;
      reassert_next <= 1'b0;
      rsp_data_reg <= 32'b0;

      wb_if_rvalid_reg <= 1'b0;
      wb_if_rdata_reg <= 32'b0;
    end else begin
      // Default: clear the one-cycle wb valid unless set below
      wb_if_rvalid_reg <= 1'b0;

      // If we previously captured a pending_issue, issue to dmem now
      if (pending_issue) begin
        dmem_req_reg <= 1'b1;
        dmem_req_addr_reg <= pending_addr;
        dmem_req_we_reg <= pending_we;
        dmem_req_be_reg <= pending_be;
        dmem_req_wdata_reg <= pending_wdata;
        pending_issue <= 1'b0;

        // Deassert ex_if_ready_o with one-cycle latency after the execute request
        // We issue here (one cycle after capture), and set ready low now
        ex_ready_reg <= 1'b0;
      end

      // Detect a grant when a request is outstanding
      if (dmem_req_reg && dmem_gnt_i) begin
        // Mark that a grant was seen; outputs must be cleared at next cycle
        grant_pending <= 1'b1;
        // Reassert readiness one cycle after the grant
        reassert_next <= 1'b1;
      end

      // Process clearing of request outputs when grant_pending is set (this is the next cycle after grant)
      if (grant_pending) begin
        dmem_req_reg <= 1'b0;
        dmem_req_we_reg <= 1'b0;
        dmem_req_addr_reg <= 32'b0;
        dmem_req_be_reg <= 4'b0;
        dmem_req_wdata_reg <= 32'b0;
        grant_pending <= 1'b0;
        // Note: for stores, reassert_next was set at grant detection and will be applied below
      end

      // Detect memory read valid
      if (dmem_rvalid_i) begin
        rsp_data_reg <= dmem_rsp_rdata_i;
        rsp_pending <= 1'b1;
        // After response, reassert ready one cycle later
        reassert_next <= 1'b1;
      end

      // Process response pending: assert wb_if_rvalid and present data this cycle
      if (rsp_pending) begin
        wb_if_rvalid_reg <= 1'b1;
        wb_if_rdata_reg <= rsp_data_reg;
        rsp_pending <= 1'b0;
      end

      // Reassert ready if scheduled
      if (reassert_next) begin
        ex_ready_reg <= 1'b1;
        reassert_next <= 1'b0;
      end

      // Accept a new request from EX stage (capture) only when ready is high
      if (!pending_issue && ex_if_req_i && ex_ready_reg) begin
        // Only accept aligned/valid accesses
        if (valid_access) begin
          pending_issue <= 1'b1;
          pending_addr <= eff_addr;
          pending_be <= be_comb;
          pending_wdata <= wdata_shifted;
          pending_we <= ex_if_we_i;
        end else begin
          // misaligned: discard request (do nothing)
        end
      end

    end
  end

endmodule
