// First-bit decoder with configurable pipeline and optional input/output registers
module cvdp_copilot_decode_firstbit
  #(
    parameter int InWidth_g = 32,
    parameter bit InReg_g = 1,
    parameter bit OutReg_g = 1,
    parameter int PlRegs_g = 1
  )
  (
    input  logic Clk,
    input  logic Rst, // async active-high

    input  logic [InWidth_g-1:0] In_Data,
    input  logic In_Valid,

    output logic [ (InWidth_g>1 ? $clog2(InWidth_g) : 1) - 1 : 0 ] Out_FirstBit,
    output logic Out_Found,
    output logic Out_Valid
  );

  // Local params
  localparam int IndexWidth_lp = (InWidth_g > 1) ? $clog2(InWidth_g) : 1;
  localparam int Pow2_lp = 1 << $clog2(InWidth_g); // next power-of-two padding width

  // Input register stage (optional)
  logic [InWidth_g-1:0] in_data_reg;
  logic in_valid_reg;

  // Source signals used for combinational decode
  logic [InWidth_g-1:0] src_data;
  logic src_valid;

  // Pad to power-of-two width
  logic [Pow2_lp-1:0] padded_src;

  // Combinational decode outputs
  logic comb_found;
  logic [IndexWidth_lp-1:0] comb_idx;

  // Pipeline storage
  // Depth PlRegs_g: shift registers of that depth; if zero, bypass

  // Pre-output (after pipeline, before optional output register)
  logic [IndexWidth_lp-1:0] pre_idx;
  logic pre_found;
  logic pre_valid;

  // Optional output registers
  logic [IndexWidth_lp-1:0] out_idx_reg;
  logic out_found_reg;
  logic out_valid_reg;

  // Assign source signals
  assign src_data  = InReg_g ? in_data_reg  : In_Data;
  assign src_valid = InReg_g ? in_valid_reg : In_Valid;

  // integer loop variables for procedural loops
  int i, j;

  // Create padded vector (MSBs zero)
  always_comb begin
    padded_src = '0;
    padded_src[InWidth_g-1:0] = src_data;
  end

  // Find if any bit set
  assign comb_found = |padded_src;

  // Function to find lowest set bit index (returns 0 when none)
  function automatic [IndexWidth_lp-1:0] find_first_idx(input logic [Pow2_lp-1:0] v);
    int k;
    bit found_local;
    begin
      find_first_idx = '0;
      found_local = 1'b0;
      for (k = 0; k < Pow2_lp; k = k + 1) begin
        if (!found_local && v[k]) begin
          find_first_idx = IndexWidth_lp'(k);
          found_local = 1'b1;
        end
      end
    end
  endfunction

  assign comb_idx = find_first_idx(padded_src);

  // Pipeline registers (if PlRegs_g > 0)
  generate
    if (PlRegs_g > 0) begin : GEN_PIPE
      // Arrays of regs
      logic [IndexWidth_lp-1:0] pipe_idx [0:PlRegs_g-1];
      logic pipe_found [0:PlRegs_g-1];
      logic pipe_valid [0:PlRegs_g-1];

      // Sequential logic: input reg (optional) and pipeline shift
      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          in_data_reg <= '0;
          in_valid_reg <= 1'b0;
          for (i = 0; i < PlRegs_g; i = i + 1) begin
            pipe_idx[i] <= '0;
            pipe_found[i] <= 1'b0;
            pipe_valid[i] <= 1'b0;
          end
          out_idx_reg <= '0;
          out_found_reg <= 1'b0;
          out_valid_reg <= 1'b0;
        end else begin
          // Optional input register update
          if (InReg_g) begin
            in_data_reg <= In_Data;
            in_valid_reg <= In_Valid;
          end

          // shift into pipeline
          pipe_idx[0]   <= comb_idx;
          pipe_found[0] <= comb_found;
          pipe_valid[0] <= src_valid;
          for (j = 1; j < PlRegs_g; j = j + 1) begin
            pipe_idx[j]   <= pipe_idx[j-1];
            pipe_found[j] <= pipe_found[j-1];
            pipe_valid[j] <= pipe_valid[j-1];
          end

          // set pre-output from last stage
          pre_idx   <= pipe_idx[PlRegs_g-1];
          pre_found <= pipe_found[PlRegs_g-1];
          pre_valid <= pipe_valid[PlRegs_g-1];

          // optional output register update
          if (OutReg_g) begin
            out_idx_reg <= pipe_idx[PlRegs_g-1];
            out_found_reg <= pipe_found[PlRegs_g-1];
            out_valid_reg <= pipe_valid[PlRegs_g-1];
          end
        end
      end

      // If OutReg_g is false, drive outputs directly from pre-output wires
      if (!OutReg_g) begin : GEN_OUT_NOP
        // pre_idx, pre_found, pre_valid are driven in always_ff above; make continuous outputs
        always_comb begin
          Out_FirstBit = pre_idx;
          Out_Found = pre_found;
          Out_Valid = pre_valid;
        end
      end else begin : GEN_OUT_REG
        // drive outputs from output registers
        always_comb begin
          Out_FirstBit = out_idx_reg;
          Out_Found = out_found_reg;
          Out_Valid = out_valid_reg;
        end
      end

    end else begin : GEN_NOPIPE
      // No pipeline stages: directly register input (if enabled), then optionally out reg
      always_ff @(posedge Clk or posedge Rst) begin
        if (Rst) begin
          in_data_reg <= '0;
          in_valid_reg <= 1'b0;
          pre_idx <= '0;
          pre_found <= 1'b0;
          pre_valid <= 1'b0;
          out_idx_reg <= '0;
          out_found_reg <= 1'b0;
          out_valid_reg <= 1'b0;
        end else begin
          if (InReg_g) begin
            in_data_reg <= In_Data;
            in_valid_reg <= In_Valid;
          end

          pre_idx <= comb_idx;
          pre_found <= comb_found;
          pre_valid <= src_valid;

          if (OutReg_g) begin
            out_idx_reg <= comb_idx;
            out_found_reg <= comb_found;
            out_valid_reg <= src_valid;
          end
        end
      end

      if (!OutReg_g) begin : GEN_OUT_NOP2
        always_comb begin
          Out_FirstBit = pre_idx;
          Out_Found = pre_found;
          Out_Valid = pre_valid;
        end
      end else begin : GEN_OUT_REG2
        always_comb begin
          Out_FirstBit = out_idx_reg;
          Out_Found = out_found_reg;
          Out_Valid = out_valid_reg;
        end
      end

    end
  endgenerate

  // Quiet potential "unused" warnings for pre_* signals when certain parameter
  // combinations leave them unreferenced in some generate branches.
  // Combine into a single reduction used-only variable.
  wire unused_pre_signals = ^{pre_valid, pre_found, pre_idx};
  // Prevent optimizer from trimming by referencing it in a dummy assign
  // (kept as a no-op)
  //synthesis translate_off
  // keep reference for lint
  //synthesis translate_on

  // When OutReg_g is true we already drive outputs from regs; ensure names exist if pipeline path created regs
  // No further code

endmodule
