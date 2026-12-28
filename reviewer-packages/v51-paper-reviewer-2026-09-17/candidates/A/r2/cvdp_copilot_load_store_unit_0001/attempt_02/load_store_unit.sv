//! ---
//! spec_md: doc/specs/load_store_unit.md
//! tags: [load_store_unit, lsu, memory, pipeline]
//! ---
//!
//! Load Store Unit (LSU) for memory access stage between EX and data-cache.
/// Load-store unit managing byte/halfword/word accesses with one-cycle request/response
/// timing offsets between EX, data-cache and WB. Align-checking discards misaligned requests.
module load_store_unit (
  input logic clk,
  input logic rst_n,
  output logic dmem_req_o,
  input logic dmem_gnt_i,
  output logic [31:0] dmem_req_addr_o,
  output logic dmem_req_we_o,
  output logic [3:0] dmem_req_be_o,
  output logic [31:0] dmem_req_wdata_o,
  input logic dmem_rvalid_i,
  input logic [31:0] dmem_rsp_rdata_i,
  input logic ex_if_req_i,
  input logic ex_if_we_i,
  input logic [1:0] ex_if_type_i,
  input logic [31:0] ex_if_wdata_i,
  input logic [31:0] ex_if_addr_base_i,
  input logic [31:0] ex_if_addr_offset_i,
  output logic ex_if_ready_o,
  output logic [31:0] wb_if_rdata_o,
  output logic wb_if_rvalid_o
);

  logic [31:0] eff_addr;
  logic [1:0] addr_lsb2;
  logic is_byte;
  logic is_half;
  logic is_word;
  // active-low reset
  // Data-cache interface
  // Execution stage interface
  // 2'b10 word, 2'b01 half, 2'b00 byte
  // Writeback interface
  // Internal registers
  logic [1:0] state_r;
  logic [1:0] state_next;
  logic [31:0] req_addr_r;
  logic [31:0] req_wdata_r;
  logic [3:0] req_be_r;
  logic req_we_r;
  logic req_is_load_r;
  logic [31:0] rsp_rdata_r;
  // combinational wires
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  assign addr_lsb2 = eff_addr[1:0];
  logic [3:0] be_calc;
  logic accept_req;
  assign is_byte = ex_if_type_i == 0;
  assign is_half = ex_if_type_i == 1;
  assign is_word = ex_if_type_i == 2;
  // combinational next-state and outputs
  always_comb begin
    // defaults
    state_next = state_r;
    dmem_req_o = 1'b0;
    dmem_req_addr_o = 0;
    dmem_req_we_o = 1'b0;
    dmem_req_be_o = 0;
    dmem_req_wdata_o = 0;
    ex_if_ready_o = 1'b0;
    wb_if_rvalid_o = 1'b0;
    wb_if_rdata_o = rsp_rdata_r;
    // compute BE
    be_calc = 0;
    if (is_byte) begin
      case (addr_lsb2)
        0: begin
          be_calc = 4'd1;
        end
        1: begin
          be_calc = 4'd2;
        end
        2: begin
          be_calc = 4'd4;
        end
        3: begin
          be_calc = 4'd8;
        end
      endcase
    end else if (is_half) begin
      case (addr_lsb2)
        0: begin
          be_calc = 4'd3;
        end
        2: begin
          be_calc = 4'd12;
        end
      endcase
    end else if (is_word) begin
      if (addr_lsb2 == 0) begin
        be_calc = 4'd15;
      end else begin
        be_calc = 4'd0;
      end
    end else begin
      be_calc = 4'd0;
    end
    accept_req = ex_if_req_i && be_calc != 0;
    // state machine
    if (state_r == 2'd0) begin
      // IDLE
      ex_if_ready_o = 1'b1;
      if (accept_req) begin
        state_next = 2'd1;
      end
    end else if (state_r == 2'd1) begin
      // SEND
      // SEND
      dmem_req_o = 1'b1;
      dmem_req_addr_o = req_addr_r;
      dmem_req_we_o = req_we_r;
      dmem_req_be_o = req_be_r;
      dmem_req_wdata_o = req_wdata_r;
      ex_if_ready_o = 1'b0;
      // deassert ready one cycle after acceptance
      if (dmem_gnt_i && req_we_r) begin
        state_next = 2'd3;
      end else begin
        // DONE
        state_next = 2'd2;
      end
    end else if (state_r == 2'd2) begin
      // WAIT
      // WAIT
      dmem_req_o = 1'b0;
      ex_if_ready_o = 1'b0;
      if (req_we_r && dmem_gnt_i || !req_we_r && dmem_rvalid_i) begin
        state_next = 2'd3;
      end
    end else if (state_r == 2'd3) begin
      // DONE
      // DONE
      ex_if_ready_o = 1'b1;
      if (req_is_load_r) begin
        wb_if_rvalid_o = 1'b1;
        wb_if_rdata_o = rsp_rdata_r;
      end
      state_next = 2'd0;
    end
    // IDLE
  end
  // sequential: state and registers
  always_ff @(posedge clk) begin
    if (rst_n == 0) begin
      state_r <= 2'd0;
      req_addr_r <= 0;
      req_wdata_r <= 0;
      req_be_r <= 0;
      req_we_r <= 1'b0;
      req_is_load_r <= 1'b0;
      rsp_rdata_r <= 0;
    end else begin
      state_r <= state_next;
      // capture request in IDLE when accepted
      if (state_r == 2'd0 && accept_req) begin
        req_addr_r <= 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
        req_wdata_r <= ex_if_wdata_i;
        req_be_r <= be_calc;
        req_we_r <= ex_if_we_i;
        req_is_load_r <= !ex_if_we_i;
      end
      // capture response data when rvalid for loads
      if (state_r == 2'd2 && dmem_rvalid_i && !req_we_r) begin
        rsp_rdata_r <= dmem_rsp_rdata_i;
      end
    end
  end

endmodule

