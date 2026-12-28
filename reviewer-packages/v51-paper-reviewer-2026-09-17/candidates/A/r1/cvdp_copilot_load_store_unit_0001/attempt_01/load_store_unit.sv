//! ---
//! spec_md: doc/specs/load_store_unit.md
//! tags: [lsu, load, store, memory]
//! ---
//!
//! Simple Load Store Unit: interfaces between EX stage and data memory (dmem).
/// Load/store unit (LSU) for byte-addressable 32-bit memory.
///
/// Accepts EX-stage load/store requests, generates dmem request bus transactions
/// (dmem_req_o, dmem_req_*), and returns load data to WB with the required
/// one-cycle acceptance/response latencies.
module load_store_unit (
  input logic clk,
  input logic rst_n,
  output logic [0:0] dmem_req_o,
  input logic [0:0] dmem_gnt_i,
  output logic [31:0] dmem_req_addr_o,
  output logic [0:0] dmem_req_we_o,
  output logic [3:0] dmem_req_be_o,
  output logic [31:0] dmem_req_wdata_o,
  input logic [0:0] dmem_rvalid_i,
  input logic [31:0] dmem_rsp_rdata_i,
  input logic [0:0] ex_if_req_i,
  input logic [0:0] ex_if_we_i,
  input logic [1:0] ex_if_type_i,
  input logic [31:0] ex_if_wdata_i,
  input logic [31:0] ex_if_addr_base_i,
  input logic [31:0] ex_if_addr_offset_i,
  output logic [0:0] ex_if_ready_o,
  output logic [31:0] wb_if_rdata_o,
  output logic [0:0] wb_if_rvalid_o
);

  logic [31:0] eff_addr;
  logic [1:0] addr_lsb;
  logic valid_access;
  logic [5:0] shift_bits;
  logic [31:0] wdata_shifted;
  // Data-cache interface
  // Execute stage interface
  // Writeback interface
  // ------------------------------------------------------------------
  // Combinational address/byte-enable calculation
  // ------------------------------------------------------------------
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  assign addr_lsb = eff_addr[1:0];
  // wire for computed byte-enable
  logic [3:0] be_comb;
  // default
  // byte access
  // halfword access: must be aligned to 2 bytes (addr_lsb[0] == 0)
  // word access: must be aligned to 4 bytes (addr_lsb == 0)
  assign valid_access = be_comb != 0;
  // align-shifted write data: place the low bytes of ex_if_wdata_i into the
  // selected byte lanes according to addr_lsb. Shift left by 8*addr_lsb.
  assign shift_bits = addr_lsb * 8;
  assign wdata_shifted = ex_if_wdata_i << shift_bits;
  // ------------------------------------------------------------------
  // Registers / state
  // ------------------------------------------------------------------
  logic [0:0] ex_ready_r;
  logic [0:0] dmem_req_r;
  logic [0:0] dmem_req_we_r;
  logic [3:0] dmem_req_be_r;
  logic [31:0] dmem_req_addr_r;
  logic [31:0] dmem_req_wdata_r;
  // staging registers for capture-before-asserting the dmem request (one-cycle
  // initiation latency)
  logic [0:0] start_pending;
  logic [0:0] cap_req_we;
  logic [3:0] cap_req_be;
  logic [31:0] cap_req_addr;
  logic [31:0] cap_req_wdata;
  // when waiting for load data from memory
  logic [0:0] waiting_rvalid;
  // writeback registers (one-cycle latency after dmem_rvalid_i)
  logic [0:0] wb_rvalid_r;
  logic [31:0] wb_rdata_r;
  // ------------------------------------------------------------------
  // Sequential behavior: capture request, assert dmem_req next cycle, handle
  // grant and rvalid, and produce wb response with one-cycle latency.
  // ------------------------------------------------------------------
  // default: wb valid is a single-cycle pulse; clear unless set below
  // Capture an incoming EX request if LSU is ready and access is valid.
  // capture fields and request will be driven next cycle
  // On the cycle after capture, assert the dmem request signals.
  // become busy (one-cycle latency): ex_ready goes low now (visible next cycle)
  // if this is a load, wait for rvalid; if store, completion is at grant
  // clear staging
  // request outstanding, wait for grant
  // Deassert request and associated control/addr/data at next clock (this update)
  // If this was a store (write-enable was 1 at sampling time), the
  // transaction is considered completed at grant and LSU can become
  // ready again with a one-cycle latency (visible next cycle).
  // Memory provides read data with dmem_rvalid_i asserted for one cycle.
  // Provide the response to WB with one-cycle latency: sample rdata now,
  // present wb_if_rvalid_o next cycle by setting wb_rvalid_r <= 1.
  // load completion also releases the LSU (one-cycle latency)
  // ------------------------------------------------------------------
  // Output bindings
  // ------------------------------------------------------------------
  assign dmem_req_o = dmem_req_r;
  assign dmem_req_addr_o = dmem_req_addr_r;
  assign dmem_req_we_o = dmem_req_we_r;
  assign dmem_req_be_o = dmem_req_be_r;
  assign dmem_req_wdata_o = dmem_req_wdata_r;
  assign ex_if_ready_o = ex_ready_r;
  assign wb_if_rdata_o = wb_rdata_r;
  assign wb_if_rvalid_o = wb_rvalid_r;
  always_comb begin
    be_comb = 4'd0;
    if (ex_if_type_i == 0) begin
      be_comb = (1 << addr_lsb);
    end else if (ex_if_type_i == 1) begin
      if (addr_lsb == 0) begin
        be_comb = 4'd3;
      end else if (addr_lsb == 2) begin
        be_comb = 4'd12;
      end else begin
        be_comb = 4'd0;
      end
    end else if (ex_if_type_i == 2) begin
      if (addr_lsb == 0) begin
        be_comb = 4'd15;
      end else begin
        be_comb = 4'd0;
      end
    end else begin
      be_comb = 4'd0;
    end
  end
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      cap_req_addr <= 0;
      cap_req_be <= 0;
      cap_req_wdata <= 0;
      cap_req_we <= 0;
      dmem_req_addr_r <= 0;
      dmem_req_be_r <= 0;
      dmem_req_r <= 0;
      dmem_req_wdata_r <= 0;
      dmem_req_we_r <= 0;
      ex_ready_r <= 1;
      start_pending <= 0;
      waiting_rvalid <= 0;
      wb_rdata_r <= 0;
      wb_rvalid_r <= 0;
    end else begin
      wb_rvalid_r <= 0;
      if (ex_if_req_i == 1 && ex_ready_r == 1 && valid_access) begin
        start_pending <= 1;
        cap_req_we <= ex_if_we_i;
        cap_req_be <= be_comb;
        cap_req_addr <= eff_addr;
        cap_req_wdata <= wdata_shifted;
      end
      if (start_pending == 1) begin
        dmem_req_r <= 1;
        dmem_req_we_r <= cap_req_we;
        dmem_req_be_r <= cap_req_be;
        dmem_req_addr_r <= cap_req_addr;
        dmem_req_wdata_r <= cap_req_wdata;
        ex_ready_r <= 0;
        waiting_rvalid <= cap_req_we == 0 ? 1 : 0;
        start_pending <= 0;
      end else if (dmem_req_r == 1) begin
        if (dmem_gnt_i == 1) begin
          dmem_req_r <= 0;
          dmem_req_we_r <= 0;
          dmem_req_be_r <= 0;
          dmem_req_addr_r <= 0;
          dmem_req_wdata_r <= 0;
          if (dmem_req_we_r == 1) begin
            ex_ready_r <= 1;
          end
        end
      end
      if (dmem_rvalid_i == 1) begin
        wb_rdata_r <= dmem_rsp_rdata_i;
        wb_rvalid_r <= 1;
        ex_ready_r <= 1;
        waiting_rvalid <= 0;
      end
    end
  end

endmodule

