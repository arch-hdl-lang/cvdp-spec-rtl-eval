// First-bit decoder with optional input/output registers and pipeline stages
module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter bit InReg_g = 1,
  parameter bit OutReg_g = 1,
  parameter int PlRegs_g = 1
)(
  input  logic Clk,
  input  logic Rst, // asynchronous active-high
  input  logic [InWidth_g-1:0] In_Data,
  input  logic In_Valid,
  output logic [$clog2(InWidth_g)-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  // Number of bits required to encode index
  localparam int BinBits_c = $clog2(InWidth_g);

  // Internal input signals (registered or direct)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;

  generate
    if (InReg_g) begin : gen_inreg
      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          in_data_r <= '0;
          in_valid_r <= 1'b0;
        end else begin
          in_data_r <= In_Data;
          in_valid_r <= In_Valid;
        end
      end
    end else begin : gen_noinreg
      // continuous assignment when not registering inputs
      assign in_data_r = In_Data;
      assign in_valid_r = In_Valid;
    end
  endgenerate

  // Combinational first-set-bit detection using one-hot extraction and
  // binary encoding per-bit to avoid integer-to-bitwidth truncation issues.
  logic [InWidth_g-1:0] one_hot;
  logic [BinBits_c-1:0] comb_idx;
  logic comb_found;

  always_comb begin
    // lowest set bit one-hot: x & (-x)
    one_hot = in_data_r & (~in_data_r + 1'b1);
    comb_found = |one_hot;
    comb_idx = '0;
    // encode index: for each binary digit, OR the one_hot bits whose
    // position has that digit set
    for (int b = 0; b < BinBits_c; b++) begin
      logic bit_accum;
      bit_accum = 1'b0;
      for (int p = 0; p < InWidth_g; p++) begin
        // if position p has bit b set, include one_hot[p]
        if ((((p >> b) & 1) != 0)) begin
          bit_accum |= one_hot[p];
        end
      end
      comb_idx[b] = bit_accum;
    end
  end

  // Pipeline registers for the decoding result
  // If PlRegs_g == 0 no pipeline registers are used
  logic [BinBits_c-1:0] post_idx;
  logic post_found;
  logic post_valid;

  generate
    if (PlRegs_g > 0) begin : gen_pipeline
      // Declare pipeline arrays
      logic [BinBits_c-1:0] idx_pipe [PlRegs_g-1:0];
      logic found_pipe [PlRegs_g-1:0];
      logic valid_pipe [PlRegs_g-1:0];

      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          for (int gi = 0; gi < PlRegs_g; gi++) begin
            idx_pipe[gi] <= '0;
            found_pipe[gi] <= 1'b0;
            valid_pipe[gi] <= 1'b0;
          end
        end else begin
          // feed first stage from combinational result
          idx_pipe[0] <= comb_idx;
          found_pipe[0] <= comb_found;
          valid_pipe[0] <= in_valid_r;
          // shift subsequent stages
          for (int gi = 1; gi < PlRegs_g; gi++) begin
            idx_pipe[gi] <= idx_pipe[gi-1];
            found_pipe[gi] <= found_pipe[gi-1];
            valid_pipe[gi] <= valid_pipe[gi-1];
          end
        end
      end

      // Output of pipeline is last stage
      assign post_idx = idx_pipe[PlRegs_g-1];
      assign post_found = found_pipe[PlRegs_g-1];
      assign post_valid = valid_pipe[PlRegs_g-1];

    end else begin : gen_nopipeline
      // No pipeline; pass combinational results through
      assign post_idx = comb_idx;
      assign post_found = comb_found;
      assign post_valid = in_valid_r;
    end
  endgenerate

  // Optional output register stage
  generate
    if (OutReg_g) begin : gen_outreg
      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          Out_FirstBit <= '0;
          Out_Found <= 1'b0;
          Out_Valid <= 1'b0;
        end else begin
          Out_FirstBit <= post_idx;
          Out_Found <= post_found;
          Out_Valid <= post_valid;
        end
      end
    end else begin : gen_nooutreg
      // Directly drive outputs
      assign Out_FirstBit = post_idx;
      assign Out_Found = post_found;
      assign Out_Valid = post_valid;
    end
  endgenerate

endmodule
