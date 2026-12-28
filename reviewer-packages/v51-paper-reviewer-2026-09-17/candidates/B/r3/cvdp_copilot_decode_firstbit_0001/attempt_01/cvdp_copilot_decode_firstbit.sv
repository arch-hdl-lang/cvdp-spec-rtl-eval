module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter bit InReg_g = 1,
  parameter bit OutReg_g = 1,
  parameter int PlRegs_g = 1
)(
  input  logic Clk,
  input  logic Rst,
  input  logic [InWidth_g-1:0] In_Data,
  input  logic In_Valid,
  output logic [$clog2(InWidth_g)-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  // number of bits to encode index
  localparam int BinBits_c = (InWidth_g > 1) ? $clog2(InWidth_g) : 1;
  // next power-of-two width for internal padding
  localparam int PWidth_lp = (1 << $clog2(InWidth_g));

  // Internal signals for registered or direct input
  logic [InWidth_g-1:0] in_data_s;
  logic in_valid_s;

  // Input register (optional)
  generate
    if (InReg_g) begin : gen_inreg
      reg [InWidth_g-1:0] in_data_r;
      reg in_valid_r;

      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          in_data_r  <= '0;
          in_valid_r <= 1'b0;
        end else begin
          in_data_r  <= In_Data;
          in_valid_r <= In_Valid;
        end
      end

      assign in_data_s  = in_data_r;
      assign in_valid_s = in_valid_r;
    end else begin : gen_noinreg
      assign in_data_s  = In_Data;
      assign in_valid_s = In_Valid;
    end
  endgenerate

  // Padded vector to next power of two (pad MSBs)
  logic [PWidth_lp-1:0] padded;
  localparam int PAD = PWidth_lp - InWidth_g;
  generate
    if (PAD > 0) begin : gen_pad
      assign padded = { {PAD{1'b0}}, in_data_s };
    end else begin : gen_nopad
      assign padded = in_data_s;
    end
  endgenerate

  // Combinational first-bit detection (scan from LSB upwards)
  logic [BinBits_c-1:0] first_idx_comb;
  logic found_comb;
  integer i;

  always_comb begin
    found_comb = 1'b0;
    first_idx_comb = '0;
    for (i = 0; i < PWidth_lp; i = i + 1) begin
      if (!found_comb && padded[i]) begin
        found_comb = 1'b1;
        first_idx_comb = i[$clog2(InWidth_g)-1:0];
      end
    end
  end

  // Pipeline registers for index/found/valid (PlRegs_g stages)
  logic [BinBits_c-1:0] stage_idx;
  logic stage_found;
  logic stage_valid;

  generate
    if (PlRegs_g > 0) begin : gen_pipeline
      // arrays of pipeline registers
      reg [BinBits_c-1:0] pipe_idx [0:PlRegs_g-1];
      reg pipe_found [0:PlRegs_g-1];
      reg pipe_valid [0:PlRegs_g-1];
      integer p;

      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          for (p = 0; p < PlRegs_g; p = p + 1) begin
            pipe_idx[p]   <= '0;
            pipe_found[p] <= 1'b0;
            pipe_valid[p] <= 1'b0;
          end
        end else begin
          // first stage captures combinational result
          pipe_idx[0]   <= first_idx_comb;
          pipe_found[0] <= found_comb;
          pipe_valid[0] <= in_valid_s;
          // shift remaining stages
          for (p = 1; p < PlRegs_g; p = p + 1) begin
            pipe_idx[p]   <= pipe_idx[p-1];
            pipe_found[p] <= pipe_found[p-1];
            pipe_valid[p] <= pipe_valid[p-1];
          end
        end
      end

      // output of pipeline is last stage
      assign stage_idx   = pipe_idx[PlRegs_g-1];
      assign stage_found = pipe_found[PlRegs_g-1];
      assign stage_valid = pipe_valid[PlRegs_g-1];
    end else begin : gen_nopipe
      // bypass pipeline
      assign stage_idx   = first_idx_comb;
      assign stage_found = found_comb;
      assign stage_valid = in_valid_s;
    end
  endgenerate

  // Optional output register
  generate
    if (OutReg_g) begin : gen_outreg
      reg [BinBits_c-1:0] out_first_r;
      reg out_found_r;
      reg out_valid_r;

      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          out_first_r <= '0;
          out_found_r <= 1'b0;
          out_valid_r <= 1'b0;
        end else begin
          // When not found, ensure index is zero
          out_first_r <= (stage_found) ? stage_idx : '0;
          out_found_r <= stage_found;
          out_valid_r <= stage_valid;
        end
      end

      assign Out_FirstBit = out_first_r;
      assign Out_Found    = out_found_r;
      assign Out_Valid    = out_valid_r;
    end else begin : gen_nooutreg
      assign Out_FirstBit = (stage_found) ? stage_idx : '0;
      assign Out_Found    = stage_found;
      assign Out_Valid    = stage_valid;
    end
  endgenerate

endmodule
