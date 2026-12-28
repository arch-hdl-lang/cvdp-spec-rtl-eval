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
    SEND_REQ = 2'd1,
    AFTER_GNT = 2'd2,
    WAIT_RVALID = 2'd3
  } load_store_unit_state_t;
  
  load_store_unit_state_t state_r, state_next;
  
  logic [31:0] req_addr_r;
  logic req_we_r;
  logic [3:0] req_be_r;
  logic [31:0] req_wdata_r;
  logic [1:0] req_type_r;
  logic present_r;
  logic ex_ready_r;
  
  logic [31:0] eff_addr;
  assign eff_addr = 32'(ex_if_addr_base_i + ex_if_addr_offset_i);
  logic [1:0] off2;
  assign off2 = eff_addr[1:0];
  
  logic [3:0] calc_be;
  logic aligned_ok;
  logic [31:0] calc_wdata;
  logic [7:0] b8;
  logic [15:0] h16;
  
  always_ff @(posedge clk or negedge rst_n) begin
    if ((!rst_n)) begin
      state_r <= IDLE;
      req_addr_r <= 0;
      req_we_r <= 1'b0;
      req_be_r <= 0;
      req_wdata_r <= 0;
      req_type_r <= 0;
      present_r <= 1'b0;
      ex_ready_r <= 1'b1;
      dmem_req_o <= 0;
      dmem_req_addr_o <= 0;
      dmem_req_we_o <= 0;
      dmem_req_be_o <= 0;
      dmem_req_wdata_o <= 0;
      ex_if_ready_o <= 1;
      wb_if_rdata_o <= 0;
      wb_if_rvalid_o <= 0;
    end else begin
      state_r <= state_next;
      dmem_req_o <= present_r;
      dmem_req_we_o <= present_r ? req_we_r : 1'b0;
      dmem_req_addr_o <= present_r ? req_addr_r : 0;
      dmem_req_be_o <= present_r ? req_be_r : 0;
      dmem_req_wdata_o <= present_r ? req_wdata_r : 0;
      ex_if_ready_o <= ex_ready_r;
      if (!dmem_rvalid_i) begin
        wb_if_rvalid_o <= 1'b0;
      end
      unique case (state_r)
        IDLE: begin
          if (ex_if_req_i && ex_if_ready_o && aligned_ok) begin
            req_addr_r <= eff_addr;
            req_we_r <= ex_if_we_i;
            req_be_r <= calc_be;
            req_wdata_r <= calc_wdata;
            req_type_r <= ex_if_type_i;
            present_r <= 1'b1;
            ex_ready_r <= 1'b0;
          end
        end
        AFTER_GNT: begin
          present_r <= 1'b0;
          if (req_we_r) begin
            ex_ready_r <= 1'b1;
          end
        end
        WAIT_RVALID: begin
          if (dmem_rvalid_i) begin
            if (req_type_r == 2) begin
              wb_if_rdata_o <= dmem_rsp_rdata_i;
            end else if (req_type_r == 1) begin
              if (req_addr_r[1:0] == 0) begin
                wb_if_rdata_o <= {16'd0, dmem_rsp_rdata_i[15:0]};
              end else begin
                wb_if_rdata_o <= {16'd0, dmem_rsp_rdata_i[31:16]};
              end
            end else if (req_type_r == 0) begin
              case (req_addr_r[1:0])
                0: begin
                  wb_if_rdata_o <= {24'd0, dmem_rsp_rdata_i[7:0]};
                end
                1: begin
                  wb_if_rdata_o <= {24'd0, dmem_rsp_rdata_i[15:8]};
                end
                2: begin
                  wb_if_rdata_o <= {24'd0, dmem_rsp_rdata_i[23:16]};
                end
                3: begin
                  wb_if_rdata_o <= {24'd0, dmem_rsp_rdata_i[31:24]};
                end
              endcase
            end else begin
              wb_if_rdata_o <= 0;
            end
            wb_if_rvalid_o <= 1'b1;
            ex_ready_r <= 1'b1;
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
        if (ex_if_req_i && ex_if_ready_o && aligned_ok) state_next = SEND_REQ;
      end
      SEND_REQ: begin
        if (dmem_gnt_i) state_next = AFTER_GNT;
      end
      AFTER_GNT: begin
        if (req_we_r) state_next = IDLE;
        else if (!req_we_r) state_next = WAIT_RVALID;
      end
      WAIT_RVALID: begin
        if (dmem_rvalid_i) state_next = IDLE;
      end
      default: state_next = state_r;
    endcase
  end
  
  always_comb begin
    calc_be = 0;
    aligned_ok = 1'b0;
    if (ex_if_type_i == 2) begin
      if (off2 == 0) begin
        calc_be = 4'd15;
        aligned_ok = 1'b1;
      end else begin
        calc_be = 0;
        aligned_ok = 1'b0;
      end
    end else if (ex_if_type_i == 1) begin
      if (off2 == 0) begin
        calc_be = 4'd3;
        aligned_ok = 1'b1;
      end else if (off2 == 2) begin
        calc_be = 4'd12;
        aligned_ok = 1'b1;
      end else begin
        calc_be = 0;
        aligned_ok = 1'b0;
      end
    end else if (ex_if_type_i == 0) begin
      if (off2 == 0) begin
        calc_be = 4'd1;
      end else if (off2 == 1) begin
        calc_be = 4'd2;
      end else if (off2 == 2) begin
        calc_be = 4'd4;
      end else begin
        calc_be = 4'd8;
      end
      aligned_ok = 1'b1;
    end else begin
      calc_be = 0;
      aligned_ok = 1'b0;
    end
    b8 = ex_if_wdata_i[7:0];
    h16 = ex_if_wdata_i[15:0];
    case (off2)
      0: begin
        calc_wdata = ex_if_type_i == 2 ? ex_if_wdata_i : ex_if_type_i == 1 ? {16'd0, h16} : {24'd0, b8};
      end
      1: begin
        calc_wdata = ex_if_type_i == 0 ? {16'd0, b8, 8'd0} : 0;
      end
      2: begin
        calc_wdata = ex_if_type_i == 1 ? {h16, 16'd0} : ex_if_type_i == 0 ? {8'd0, b8, 16'd0} : 0;
      end
      3: begin
        calc_wdata = ex_if_type_i == 0 ? {b8, 24'd0} : 0;
      end
    endcase
    unique case (state_r)
      IDLE: begin
      end
      SEND_REQ: begin
      end
      AFTER_GNT: begin
      end
      WAIT_RVALID: begin
      end
      default: ;
    endcase
  end
  
  // synopsys translate_off
  _auto_reach_IDLE: cover property (@(posedge clk) state_r == IDLE);
  _auto_reach_SEND_REQ: cover property (@(posedge clk) state_r == SEND_REQ);
  _auto_reach_AFTER_GNT: cover property (@(posedge clk) state_r == AFTER_GNT);
  _auto_reach_WAIT_RVALID: cover property (@(posedge clk) state_r == WAIT_RVALID);
  _auto_tr_IDLE_to_SEND_REQ: cover property (@(posedge clk) state_r == IDLE && state_next == SEND_REQ);
  _auto_tr_SEND_REQ_to_AFTER_GNT: cover property (@(posedge clk) state_r == SEND_REQ && state_next == AFTER_GNT);
  _auto_tr_AFTER_GNT_to_IDLE: cover property (@(posedge clk) state_r == AFTER_GNT && state_next == IDLE);
  _auto_tr_AFTER_GNT_to_WAIT_RVALID: cover property (@(posedge clk) state_r == AFTER_GNT && state_next == WAIT_RVALID);
  _auto_tr_WAIT_RVALID_to_IDLE: cover property (@(posedge clk) state_r == WAIT_RVALID && state_next == IDLE);
  // synopsys translate_on

endmodule

