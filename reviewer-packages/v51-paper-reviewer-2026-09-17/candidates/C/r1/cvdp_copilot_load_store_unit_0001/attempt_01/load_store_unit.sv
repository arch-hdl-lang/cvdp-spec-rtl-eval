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
    REQSENT = 2'd1,
    WAITLOADDATA = 2'd2,
    WBISSUE = 2'd3
  } load_store_unit_state_t;
  
  load_store_unit_state_t state_r, state_next;
  
  logic [31:0] lat_addr;
  logic lat_we;
  logic [3:0] lat_be;
  logic [31:0] lat_wdata;
  logic [31:0] wb_data_lat;
  
  logic [31:0] eff_addr;
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  logic [1:0] addr_lsb;
  assign addr_lsb = eff_addr[1:0];
  logic [3:0] computed_be;
  assign computed_be = ((ex_if_type_i == 2) ? ((addr_lsb == 0) ? 4'd15 : 0) : ((ex_if_type_i == 1) ? ((addr_lsb == 0) ? 4'd3 : ((addr_lsb == 2) ? 4'd12 : 0)) : ((ex_if_type_i == 0) ? ((addr_lsb == 0) ? 4'd1 : ((addr_lsb == 1) ? 4'd2 : ((addr_lsb == 2) ? 4'd4 : 4'd8))) : 0)));
  logic addr_aligned;
  assign addr_aligned = ((ex_if_type_i == 2) ? addr_lsb == 0 : ((ex_if_type_i == 1) ? addr_lsb == 0 || addr_lsb == 2 : ((ex_if_type_i == 0) ? 1'b1 : 1'b0)));
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= IDLE;
      lat_addr <= 0;
      lat_we <= 0;
      lat_be <= 0;
      lat_wdata <= 0;
      wb_data_lat <= 0;
    end else begin
      state_r <= state_next;
      unique case (state_r)
        IDLE: begin
          // Data-cache interface
          // Execution stage interface
          // Writeback interface
          // Local registers for latched request and internal state
          // Effective address and byte-enable calculation (combinational)
          // combinational defaults applied every state
          // default outputs — most states drive these low/zero
          // preserved until updated
          // latch request when accepted (sampled at clock edge before transition)
          if (ex_if_req_i && ex_if_ready_o && addr_aligned) begin
            lat_addr <= eff_addr;
            lat_we <= ex_if_we_i;
            lat_be <= computed_be;
            lat_wdata <= ex_if_wdata_i;
          end
        end
        WAITLOADDATA: begin
          // lat_type not needed; type encoded via lat_be/lat_we
          // ready to accept
          // assert request to dmem; these signals are visible while in this state
          // transitions: when grant observed, stores complete and loads move to wait for data
          // store complete -> go idle next cycle
          // load granted -> wait for rvalid
          // after grant we deassert req (default comb clears dmem_req_o)
          // latch incoming read data when rvalid observed (sample now so wb can be issued next cycle)
          if (dmem_rvalid_i) begin
            wb_data_lat <= dmem_rsp_rdata_i;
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
        if (ex_if_req_i && ex_if_ready_o && addr_aligned) state_next = REQSENT;
      end
      REQSENT: begin
        if (dmem_gnt_i && lat_we) state_next = IDLE;
        else if (dmem_gnt_i && !lat_we) state_next = WAITLOADDATA;
      end
      WAITLOADDATA: begin
        if (dmem_rvalid_i) state_next = WBISSUE;
      end
      WBISSUE: begin
        state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    dmem_req_o = 1'b0;
    dmem_req_addr_o = 0;
    dmem_req_we_o = 1'b0;
    dmem_req_be_o = 0;
    dmem_req_wdata_o = 0;
    wb_if_rvalid_o = 1'b0;
    wb_if_rdata_o = wb_data_lat;
    ex_if_ready_o = 1'b0;
    unique case (state_r)
      IDLE: begin
        ex_if_ready_o = 1'b1;
      end
      REQSENT: begin
        dmem_req_o = 1'b1;
        dmem_req_addr_o = lat_addr;
        dmem_req_we_o = lat_we;
        dmem_req_be_o = lat_be;
        dmem_req_wdata_o = lat_wdata;
        ex_if_ready_o = 1'b0;
      end
      WAITLOADDATA: begin
        ex_if_ready_o = 1'b0;
      end
      WBISSUE: begin
        // issue writeback valid and present latched data (one-cycle)
        wb_if_rvalid_o = 1'b1;
        wb_if_rdata_o = wb_data_lat;
        ex_if_ready_o = 1'b1;
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_Idle: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_ReqSent: cover property (@(posedge clk) state_r == REQSENT);
  _auto_reach_WaitLoadData: cover property (@(posedge clk) state_r == WAITLOADDATA);
  _auto_reach_WBIssue: cover property (@(posedge clk) state_r == WBISSUE);
  _auto_tr_IDLE_to_REQSENT: cover property (@(posedge clk) state_r == IDLE && state_next == REQSENT);
  _auto_tr_REQSENT_to_IDLE: cover property (@(posedge clk) state_r == REQSENT && state_next == IDLE);
  _auto_tr_REQSENT_to_WAITLOADDATA: cover property (@(posedge clk) state_r == REQSENT && state_next == WAITLOADDATA);
  _auto_tr_WAITLOADDATA_to_WBISSUE: cover property (@(posedge clk) state_r == WAITLOADDATA && state_next == WBISSUE);
  _auto_tr_WBISSUE_to_IDLE: cover property (@(posedge clk) state_r == WBISSUE && state_next == IDLE);
  // synopsys translate_on

endmodule

// ready one cycle after response
// after issuing one-cycle WB, return to idle
