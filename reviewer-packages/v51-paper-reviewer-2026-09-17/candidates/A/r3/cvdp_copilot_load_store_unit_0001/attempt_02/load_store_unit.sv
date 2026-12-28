//! ---
//! spec_md: doc/specs/load_store_unit.md
//! tags: [load_store, memory, lsu]
//! ---
//!
//! Simple Load/Store Unit (LSU) for 32-bit byte-addressable memory.
/// Load/store unit connecting EX stage to data-cache memory.
/// Accepts aligned byte/halfword/word accesses, issues dmem requests,
/// and returns load data to WB. Uses a small FSM to manage request/grant/response.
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

  typedef enum logic [1:0] {
    IDLE = 2'd0,
    WAIT_GRANT = 2'd1,
    WAIT_RVALID = 2'd2
  } load_store_unit_state_t;
  
  load_store_unit_state_t state_r, state_next;
  
  logic pending_is_store;
  
  logic [31:0] eff_addr;
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  logic [1:0] addr_lsb;
  assign addr_lsb = eff_addr[1:0];
  
  logic [3:0] be_decode;
  logic type_ok;
  logic misaligned;
  logic accept_req;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= IDLE;
      pending_is_store <= 0;
      dmem_req_o <= 0;
      dmem_req_addr_o <= 0;
      dmem_req_we_o <= 0;
      dmem_req_be_o <= 0;
      dmem_req_wdata_o <= 0;
      wb_if_rdata_o <= 0;
      wb_if_rvalid_o <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Data-cache interface
          // Execution stage interface
          // 2'b10 = word, 2'b01 = halfword, 2'b00 = byte
          // Writeback interface
          /// Internal datapath registers
          // remembers request kind across cycles
          /// Combinational helpers declared at FSM scope
          // default combinational values
          // word (4 bytes) — requires addr_lsb == 0
          // halfword (2 bytes) — requires addr_lsb[0] == 0
          // bytes [1:0]
          // bytes [3:2]
          // will be treated as misaligned
          // byte access — select single byte using addr_lsb
          // unsupported type — treat as misaligned/invalid
          // accept request when EX asserts req, LSU ready, type ok and aligned
          // compute acceptance based on FSM state (IDLE) instead of the
          // combinational ready net to avoid ordering/scheduling races
          // drive ready combinationally from the FSM state so it is
          // visible to the EX stage without reg startup races
          // when accepted, issue dmem request next cycle (pipe_reg outputs)
          // default deasserts (ensure single-cycle wb valid behavior)
          wb_if_rvalid_o <= 1'b0;
          if (accept_req) begin
            // capture whether this is a store and present request to dmem next cycle
            pending_is_store <= ex_if_we_i;
            dmem_req_o <= 1'b1;
            dmem_req_addr_o <= eff_addr;
            dmem_req_we_o <= ex_if_we_i;
            dmem_req_be_o <= be_decode;
            dmem_req_wdata_o <= ex_if_wdata_i;
          end
        end
        WAIT_GRANT: begin
          // ready is driven combinationally; do not assign here
          // transition when we issued a request
          // keep wb valid low unless set by a later load response
          wb_if_rvalid_o <= 1'b0;
          // hold request until grant; dmem_req_o was set on previous cycle
          if (dmem_gnt_i) begin
            // deassert request at next cycle
            dmem_req_o <= 1'b0;
            dmem_req_we_o <= 1'b0;
            dmem_req_addr_o <= 0;
            dmem_req_be_o <= 0;
            dmem_req_wdata_o <= 0;
            // remember: pending_is_store updated here to clear the pending flag
            pending_is_store <= pending_is_store;
          end
        end
        WAIT_RVALID: begin
          // keep until transition
          // clear request signals (should already be cleared) and default wb valid low
          dmem_req_o <= 1'b0;
          dmem_req_we_o <= 1'b0;
          dmem_req_addr_o <= 0;
          dmem_req_be_o <= 0;
          dmem_req_wdata_o <= 0;
          if (dmem_rvalid_i) begin
            // capture read data and present to WB one cycle later
            wb_if_rdata_o <= dmem_rsp_rdata_i;
            wb_if_rvalid_o <= 1'b1;
            // ready is driven combinationally; do not assign here
            // transaction complete
            pending_is_store <= 1'b0;
          end else begin
            // ensure wb valid is deasserted until response
            wb_if_rvalid_o <= 1'b0;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      IDLE: begin
        if (accept_req) state_next = WAIT_GRANT;
      end
      WAIT_GRANT: begin
        if (dmem_gnt_i && pending_is_store) state_next = IDLE;
        else if (dmem_gnt_i && !pending_is_store) state_next = WAIT_RVALID;
      end
      WAIT_RVALID: begin
        if (dmem_rvalid_i) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    be_decode = 4'd0;
    type_ok = 1'b0;
    misaligned = 1'b0;
    if (ex_if_type_i == 2) begin
      be_decode = 4'd15;
      type_ok = 1'b1;
      misaligned = addr_lsb != 0;
    end else if (ex_if_type_i == 1) begin
      type_ok = 1'b1;
      misaligned = addr_lsb[0] != 0;
      if (addr_lsb == 0) begin
        be_decode = 4'd3;
      end else if (addr_lsb == 2) begin
        be_decode = 4'd12;
      end else begin
        be_decode = 4'd0;
      end
    end else if (ex_if_type_i == 0) begin
      type_ok = 1'b1;
      misaligned = 1'b0;
      if (addr_lsb == 0) begin
        be_decode = 4'd1;
      end else if (addr_lsb == 1) begin
        be_decode = 4'd2;
      end else if (addr_lsb == 2) begin
        be_decode = 4'd4;
      end else begin
        be_decode = 4'd8;
      end
    end else begin
      type_ok = 1'b0;
      misaligned = 1'b1;
      be_decode = 4'd0;
    end
    accept_req = ex_if_req_i && state_r == IDLE && type_ok && !misaligned;
    ex_if_ready_o = state_r == IDLE;
    unique case (state_r)
      IDLE: begin
      end
      WAIT_GRANT: begin
      end
      WAIT_RVALID: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst_n |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: load_store_unit.state_r = %0d", state_r);
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_WAIT_GRANT: cover property (@(posedge clk) state_r == WAIT_GRANT);
  _auto_reach_WAIT_RVALID: cover property (@(posedge clk) state_r == WAIT_RVALID);
  _auto_tr_IDLE_to_WAIT_GRANT: cover property (@(posedge clk) state_r == IDLE && state_next == WAIT_GRANT);
  _auto_tr_WAIT_GRANT_to_IDLE: cover property (@(posedge clk) state_r == WAIT_GRANT && state_next == IDLE);
  _auto_tr_WAIT_GRANT_to_WAIT_RVALID: cover property (@(posedge clk) state_r == WAIT_GRANT && state_next == WAIT_RVALID);
  _auto_tr_WAIT_RVALID_to_IDLE: cover property (@(posedge clk) state_r == WAIT_RVALID && state_next == IDLE);
  // synopsys translate_on

endmodule

