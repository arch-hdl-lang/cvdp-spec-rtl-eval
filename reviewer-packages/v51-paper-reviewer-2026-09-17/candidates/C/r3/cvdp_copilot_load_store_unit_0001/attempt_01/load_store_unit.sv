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
    READY = 2'd0,
    REQ = 2'd1,
    WAIT_RSP = 2'd2
  } load_store_unit_state_t;
  
  load_store_unit_state_t state_r, state_next;
  
  logic [31:0] saved_addr;
  logic [31:0] saved_wdata;
  logic [3:0] saved_be;
  logic saved_we;
  logic [31:0] resp_r;
  logic wb_pulse_r;
  
  logic [31:0] eff_addr;
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  
  logic access_ok;
  logic [3:0] be_mask;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= READY;
      saved_addr <= 0;
      saved_wdata <= 0;
      saved_be <= 0;
      saved_we <= 1'b0;
      resp_r <= 0;
      wb_pulse_r <= 1'b0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        READY: begin
          // Clock & reset
          // Data-cache interface
          // Execution stage interface
          // Writeback interface
          // Datapath registers and saved request fields
          // Response register and pulse for wb valid
          // Combinational effective address, offset, and access test
          // wrap add
          // defaults for outputs
          // reflect latched response
          // compute access_ok and byte-enable mask based on type + address LSBs
          // word access; require align 4
          // halfword; require align 2 (LSBs 00 or 10)
          // least-significant two bytes
          // most-significant two bytes
          // byte
          // invalid type
          // ready to accept requests
          // wb pulse visible in READY cycle immediately after response was captured
          // Clear wb pulse after it's been observed for one cycle
          if (wb_pulse_r) begin
            wb_pulse_r <= 1'b0;
          end
          // Accept request when presented and aligned
          if (ex_if_req_i && access_ok) begin
            // capture request fields; seq assigns take effect when state changes
            saved_addr <= eff_addr;
            saved_wdata <= ex_if_wdata_i;
            saved_be <= be_mask;
            saved_we <= ex_if_we_i;
          end
        end
        WAIT_RSP: begin
          // saved_type not required by current design; omit
          // present request to memory while in REQ state
          // deassert ready while request outstanding
          // On grant: stores complete immediately; loads advance to wait-for-response
          // keep ready low while waiting for response
          // when memory provides read data, latch it and pulse wb next cycle
          if (dmem_rvalid_i) begin
            resp_r <= dmem_rsp_rdata_i;
            wb_pulse_r <= 1'b1;
          end
        end
        default: ;
      endcase
    end
  end
  
  always_comb begin
    state_next = state_r; // hold by default
    unique case (state_r)
      READY: begin
        if (ex_if_req_i && access_ok) state_next = REQ;
      end
      REQ: begin
        if (dmem_gnt_i && saved_we) state_next = READY;
        else if (dmem_gnt_i && !saved_we) state_next = WAIT_RSP;
      end
      WAIT_RSP: begin
        if (dmem_rvalid_i) state_next = READY;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    dmem_req_o = 1'b0;
    dmem_req_we_o = 1'b0;
    dmem_req_addr_o = 0;
    dmem_req_be_o = 0;
    dmem_req_wdata_o = 0;
    ex_if_ready_o = 1'b0;
    wb_if_rvalid_o = 1'b0;
    wb_if_rdata_o = resp_r;
    access_ok = 1'b0;
    be_mask = 0;
    if (ex_if_type_i == 2) begin
      if (eff_addr[1:0] == 0) begin
        access_ok = 1'b1;
        be_mask = 4'd15;
      end else begin
        access_ok = 1'b0;
        be_mask = 0;
      end
    end else if (ex_if_type_i == 1) begin
      if (eff_addr[1:0] == 0) begin
        access_ok = 1'b1;
        be_mask = 4'd3;
      end else if (eff_addr[1:0] == 2) begin
        access_ok = 1'b1;
        be_mask = 4'd12;
      end else begin
        access_ok = 1'b0;
        be_mask = 0;
      end
    end else if (ex_if_type_i == 0) begin
      access_ok = 1'b1;
      if (eff_addr[1:0] == 0) begin
        be_mask = 4'd1;
      end else if (eff_addr[1:0] == 1) begin
        be_mask = 4'd2;
      end else if (eff_addr[1:0] == 2) begin
        be_mask = 4'd4;
      end else begin
        be_mask = 4'd8;
      end
    end else begin
      access_ok = 1'b0;
      be_mask = 0;
    end
    unique case (state_r)
      READY: begin
        ex_if_ready_o = 1'b1;
        wb_if_rvalid_o = wb_pulse_r;
        wb_if_rdata_o = resp_r;
      end
      REQ: begin
        dmem_req_o = 1'b1;
        dmem_req_we_o = saved_we;
        dmem_req_addr_o = saved_addr;
        dmem_req_be_o = saved_be;
        dmem_req_wdata_o = saved_wdata;
        ex_if_ready_o = 1'b0;
      end
      WAIT_RSP: begin
        ex_if_ready_o = 1'b0;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_legal_state: assert property (@(posedge clk) rst_n |-> state_r < 3)
    else $fatal(1, "FSM ILLEGAL STATE: load_store_unit.state_r = %0d", state_r);
  _auto_reach_READY: cover property (@(posedge clk) state_r == READY);
  _auto_reach_REQ: cover property (@(posedge clk) state_r == REQ);
  _auto_reach_WAIT_RSP: cover property (@(posedge clk) state_r == WAIT_RSP);
  _auto_tr_READY_to_REQ: cover property (@(posedge clk) state_r == READY && state_next == REQ);
  _auto_tr_REQ_to_READY: cover property (@(posedge clk) state_r == REQ && state_next == READY);
  _auto_tr_REQ_to_WAIT_RSP: cover property (@(posedge clk) state_r == REQ && state_next == WAIT_RSP);
  _auto_tr_WAIT_RSP_to_READY: cover property (@(posedge clk) state_r == WAIT_RSP && state_next == READY);
  // synopsys translate_on

endmodule

