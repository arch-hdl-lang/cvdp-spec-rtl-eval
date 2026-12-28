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
  logic [1:0] addr_lsb;
  logic valid_access;
  logic [3:0] be_comb;
  logic [31:0] wdata_shifted;
  assign addr_lsb = eff_addr[1:0];

  always_comb begin
    be_comb = 4'b0000;
    wdata_shifted = 32'b0;
    valid_access = 1'b0;
    case (ex_if_type_i)
      byte_t: begin
        valid_access = 1'b1;
        case (addr_lsb)
          2'b00: be_comb = 4'b0001;
          2'b01: be_comb = 4'b0010;
          2'b10: be_comb = 4'b0100;
          2'b11: be_comb = 4'b1000;
        endcase
        wdata_shifted = ex_if_wdata_i << (addr_lsb * 8);
      end
      half_t: begin
        if (addr_lsb == 2'b00) begin
          valid_access = 1'b1;
          be_comb = 4'b0011;
          wdata_shifted = ex_if_wdata_i << 0;
        end else if (addr_lsb == 2'b10) begin
          valid_access = 1'b1;
          be_comb = 4'b1100;
          wdata_shifted = ex_if_wdata_i << 16;
        end else begin
          valid_access = 1'b0;
        end
      end
      word_t: begin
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

  // FSM states
  typedef enum logic [1:0] {
    IDLE = 2'd0,
    REQ  = 2'd1,
    WAIT_RSP = 2'd2
  } state_e;
  state_e state_reg;

  // captured request fields (sampled when EX request is accepted)
  logic        req_we_reg;

  // dmem outputs register
  logic dmem_req_reg;
  logic dmem_req_we_reg;
  logic [31:0] dmem_req_addr_reg;
  logic [3:0]  dmem_req_be_reg;
  logic [31:0] dmem_req_wdata_reg;

  // handshake flags for multi-cycle operations
  logic grant_seen;    // grant observed in REQ; used to clear outputs next cycle
  logic rsp_seen;      // rvalid observed; used to deliver wb next cycle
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
      state_reg <= IDLE;

      dmem_req_reg <= 1'b0;
      dmem_req_we_reg <= 1'b0;
      dmem_req_addr_reg <= 32'b0;
      dmem_req_be_reg <= 4'b0;
      dmem_req_wdata_reg <= 32'b0;

      req_we_reg <= 1'b0;

      grant_seen <= 1'b0;
      rsp_seen <= 1'b0;
      rsp_data_reg <= 32'b0;

      wb_if_rvalid_reg <= 1'b0;
      wb_if_rdata_reg <= 32'b0;
    end else begin
      // default clear one-cycle outputs
      wb_if_rvalid_reg <= 1'b0;

      // state machine
      case (state_reg)
        IDLE: begin
          // ready when idle
          ex_ready_reg <= 1'b1;
          // accept request and immediately issue dmem request this cycle
          if (ex_if_req_i && ex_ready_reg && valid_access) begin
            // capture and drive request outputs immediately
            dmem_req_reg       <= 1'b1;
            dmem_req_addr_reg  <= eff_addr;
            dmem_req_we_reg    <= ex_if_we_i;
            dmem_req_be_reg    <= be_comb;
            dmem_req_wdata_reg <= wdata_shifted;
            // record type for later response handling
            req_we_reg <= ex_if_we_i;
            // leave ready low while handling transaction
            ex_ready_reg <= 1'b0;
            // move to REQ to wait for grant/response
            state_reg <= REQ;
          end
        end

        REQ: begin
          // keep driving dmem_req until grant_seen triggers clear
          dmem_req_reg       <= dmem_req_reg;
          dmem_req_addr_reg  <= dmem_req_addr_reg;
          dmem_req_we_reg    <= dmem_req_we_reg;
          dmem_req_be_reg    <= dmem_req_be_reg;
          dmem_req_wdata_reg <= dmem_req_wdata_reg;

          // detect grant; schedule clearing of dmem outputs next cycle via grant_seen
          if (dmem_gnt_i) begin
            grant_seen <= 1'b1;
          end
          // if grant was seen in previous cycle, clear outputs now and progress
          if (grant_seen) begin
            // clear request outputs
            dmem_req_reg <= 1'b0;
            dmem_req_we_reg <= 1'b0;
            dmem_req_addr_reg <= 32'b0;
            dmem_req_be_reg <= 4'b0;
            dmem_req_wdata_reg <= 32'b0;
            grant_seen <= 1'b0;
            // after grant, if it was a store, become ready; if load, wait for response
            if (req_we_reg) begin
              ex_ready_reg <= 1'b1;
              state_reg <= IDLE;
            end else begin
              // load: wait for memory response
              state_reg <= WAIT_RSP;
            end
          end
        end

        WAIT_RSP: begin
          // while waiting, ensure request outputs are cleared and not ready
          dmem_req_reg <= 1'b0;
          ex_ready_reg <= 1'b0;
          // when dmem provides read data, capture and schedule wb next cycle
          if (dmem_rvalid_i) begin
            rsp_data_reg <= dmem_rsp_rdata_i;
            rsp_seen <= 1'b1;
          end
          if (rsp_seen) begin
            // deliver response to WB and become ready next cycle
            wb_if_rvalid_reg <= 1'b1;
            wb_if_rdata_reg <= rsp_data_reg;
            rsp_seen <= 1'b0;
            ex_ready_reg <= 1'b1;
            state_reg <= IDLE;
          end
        end

        default: state_reg <= IDLE;
      endcase
    end
  end

endmodule
