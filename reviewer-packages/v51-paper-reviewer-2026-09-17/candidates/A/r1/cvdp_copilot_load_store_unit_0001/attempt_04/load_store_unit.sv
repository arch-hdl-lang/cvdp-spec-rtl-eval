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
  // computed byte-enable
  logic [3:0] be_comb;
  assign valid_access = be_comb != 0;
  // align-shifted write data: place the low bytes of ex_if_wdata_i into the
  // selected byte lanes according to addr_lsb. Shift left by 8*addr_lsb.
  assign shift_bits = addr_lsb * 8;
  assign wdata_shifted = ex_if_wdata_i << shift_bits;
  // ------------------------------------------------------------------
  // Registers / state
  // ------------------------------------------------------------------
  logic [0:0] ex_ready_r;
  // actual dmem request outputs (asserted when request is issued)
  logic [0:0] dmem_req_r;
  logic [0:0] dmem_req_we_r;
  logic [3:0] dmem_req_be_r;
  logic [31:0] dmem_req_addr_r;
  logic [31:0] dmem_req_wdata_r;
  // capture registers sampled when EX request is accepted (cycle N)
  logic [31:0] cap_addr_r;
  logic [31:0] cap_wdata_r;
  logic [3:0] cap_be_r;
  logic [0:0] cap_we_r;
  // staging flags to move values one cycle later
  logic [0:0] issue_req_next;
  // when set, assert dmem_req next cycle
  logic [0:0] ready_set_next;
  // when set, reassert ex_ready next cycle
  // when waiting for load data from memory
  logic [0:0] waiting_rvalid;
  // writeback staging: when dmem_rvalid_i seen, sample data and present to WB next cycle
  logic [0:0] wb_pending;
  logic [0:0] wb_rvalid_r;
  logic [31:0] wb_rdata_r;
  logic [31:0] wb_cap_data;
  // ------------------------------------------------------------------
  // Sequential behavior implementing the required one-cycle sequencing:
  //  - Accept EX request when ex_ready_r == 1 and valid_access. Capture
  //    control/address/data in cap_* and set issue_req_next = 1 so the
  //    actual dmem_req_* are driven at the next clock edge.
  //  - When issue_req_next is processed, assert dmem_req_r and drive the
  //    dmem_* outputs from captured values; also deassert ex_ready_r at that
  //    time (one-cycle latency).
  //  - On dmem grant, deassert the request and schedule ready_set_next so
  //    ex_ready_r is reasserted one cycle later.
  //  - On dmem_rvalid_i, sample read data into wb_cap_data and set wb_pending
  //    so wb_if_rvalid_o and wb_if_rdata_o update the next cycle. Also
  //    schedule ready_set_next so LSU becomes ready next cycle.
  // ------------------------------------------------------------------
  // default clear single-cycle outputs
  // If we need to issue the captured request now, create dmem request from captured values
  // this is the cycle where LSU becomes busy (one-cycle latency from EX request)
  // Accept a new EX request when ready and access valid. Capture values and
  // schedule the actual dmem request for the next cycle.
  // indicate that for loads we are waiting for rvalid after the grant
  // do not change ex_ready_r now; it will be deasserted when request is issued
  // Handle a granted request (store completion or read request acknowledged)
  // on grant, deassert request and its controls at this clock edge
  // schedule ready reassertion one cycle later
  // Memory provides read data (dmem_rvalid_i == 1 for one cycle). Sample it
  // and provide the WB response next cycle.
  // load completion also schedules LSU ready reassertion one cycle later
  // If WB pending from prior cycle, present the read data and pulse rvalid
  // Process any scheduled ready reassertion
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
      cap_addr_r <= 0;
      cap_be_r <= 0;
      cap_wdata_r <= 0;
      cap_we_r <= 0;
      dmem_req_addr_r <= 0;
      dmem_req_be_r <= 0;
      dmem_req_r <= 0;
      dmem_req_wdata_r <= 0;
      dmem_req_we_r <= 0;
      ex_ready_r <= 1;
      issue_req_next <= 0;
      ready_set_next <= 0;
      waiting_rvalid <= 0;
      wb_cap_data <= 0;
      wb_pending <= 0;
      wb_rdata_r <= 0;
      wb_rvalid_r <= 0;
    end else begin
      wb_rvalid_r <= 0;
      if (issue_req_next == 1) begin
        dmem_req_r <= 1;
        dmem_req_we_r <= cap_we_r;
        dmem_req_be_r <= cap_be_r;
        dmem_req_addr_r <= cap_addr_r;
        dmem_req_wdata_r <= cap_wdata_r;
        ex_ready_r <= 0;
        issue_req_next <= 0;
      end
      if (ex_if_req_i == 1 && ex_ready_r == 1 && valid_access) begin
        cap_addr_r <= eff_addr;
        cap_wdata_r <= wdata_shifted;
        cap_be_r <= be_comb;
        cap_we_r <= ex_if_we_i;
        issue_req_next <= 1;
        waiting_rvalid <= ex_if_we_i == 0 ? 1 : 0;
      end
      if (dmem_req_r == 1 && dmem_gnt_i == 1) begin
        dmem_req_r <= 0;
        dmem_req_we_r <= 0;
        dmem_req_be_r <= 0;
        dmem_req_addr_r <= 0;
        dmem_req_wdata_r <= 0;
        ready_set_next <= 1;
      end
      if (dmem_rvalid_i == 1) begin
        wb_cap_data <= dmem_rsp_rdata_i;
        wb_pending <= 1;
        waiting_rvalid <= 0;
        ready_set_next <= 1;
      end
      if (wb_pending == 1) begin
        wb_rdata_r <= wb_cap_data;
        wb_rvalid_r <= 1;
        wb_pending <= 0;
      end
      if (ready_set_next == 1) begin
        ex_ready_r <= 1;
        ready_set_next <= 0;
      end
    end
  end

endmodule

