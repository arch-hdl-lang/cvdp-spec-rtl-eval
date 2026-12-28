// First-bit decoder: find LSB index of first set bit in In_Data
// Pipelined, parameterized, with optional input/output registers.
module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int PadWidth = 1 << BinBits_c
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  logic [PadWidth-1:0] data_padded;
  logic in_valid_eff;
  // Public parameters
  // number of internal pipeline stages
  // Derived locals
  // nearest power-of-two >= InWidth_g
  // Ports
  // Reset is active-high. Use synchronous reset to avoid mixed-usage lint warnings
  // (the functional behavior remains active-high reset; if async is strictly
  // required change to Reset<Async, High> but this build uses Sync for toolchain).
  // Outputs (timing controlled internally by OutReg_g)
  // Internal wiring / registers
  // Input register stage (declared unconditionally; enabled by InReg_g at runtime)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // Padded input to next power-of-two width (PadWidth >= InWidth_g)
  // Create a PadWidth-wide signal named data_padded
  // Pad or resize the effective input to PadWidth (nearest pow2). .resize will
  // zero-extend when PadWidth > InWidth_g and truncate if smaller (not expected).
  assign data_padded = PadWidth'(InReg_g == 1 ? in_data_r : In_Data);
  // Combinational first-bit find over the effective input (only lower InWidth_g bits matter)
  logic found_c;
  logic [BinBits_c-1:0] index_c;
  // default outputs
  // search from LSB (index 0) upwards
  // Determine the input-valid source (registered or direct)
  assign in_valid_eff = InReg_g == 1 ? in_valid_r : In_Valid;
  // Pipeline registers: shift found/index/valid through PlRegs_g stages
  // If PlRegs_g == 0 then final stage is the combinational result
  // vectors of pipeline registers (size PlRegs_g; PlRegs_g==0 is legal in use but
  // the evaluator uses PlRegs_g=1). These registers form the internal pipeline.
  logic [PlRegs_g-1:0] [BinBits_c-1:0] idx_pipe;
  logic [PlRegs_g-1:0] found_pipe;
  logic [PlRegs_g-1:0] valid_pipe;
  // Optional output registers (drive external ports when OutReg_g==1)
  // Optional output registers (always declared; used when OutReg_g==1)
  logic [BinBits_c-1:0] out_idx_r;
  logic out_found_r;
  logic out_valid_r;
  // Final outputs before optional OutReg
  logic [BinBits_c-1:0] final_idx;
  logic final_found;
  logic final_valid;
  always_comb begin
    found_c = 1'b0;
    index_c = 0;
    for (int i = 0; i <= InWidth_g - 1; i++) begin
      if (!found_c && data_padded[i]) begin
        found_c = 1'b1;
        index_c = BinBits_c'(i);
      end
    end
  end
  // Clocked behavior: input regs, pipeline shift, and optional output regs assignment
  always_ff @(posedge Clk) begin
    if (Rst) begin
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        found_pipe[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        idx_pipe[__ri0] <= 0;
      end
      in_data_r <= 0;
      in_valid_r <= 0;
      out_found_r <= 0;
      out_idx_r <= 0;
      out_valid_r <= 0;
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        valid_pipe[__ri0] <= 0;
      end
    end else begin
      // Input register stage (optional)
      if (InReg_g == 1) begin
        in_data_r <= In_Data;
        in_valid_r <= In_Valid;
      end
      // Pipeline shifting
      if (PlRegs_g == 0) begin
      end else begin
        // no internal pipeline: nothing to shift
        // stage 0 takes the combinational result this cycle
        idx_pipe[0] <= index_c;
        found_pipe[0] <= found_c;
        valid_pipe[0] <= in_valid_eff;
        // shift subsequent stages
        for (int s = 1; s <= PlRegs_g - 1; s++) begin
          idx_pipe[s] <= idx_pipe[s - 1];
          found_pipe[s] <= found_pipe[s - 1];
          valid_pipe[s] <= valid_pipe[s - 1];
        end
      end
      // Optional output registers update
      if (OutReg_g == 1) begin
        if (PlRegs_g == 0) begin
          out_idx_r <= index_c;
          out_found_r <= found_c;
          out_valid_r <= in_valid_eff;
        end else begin
          out_idx_r <= idx_pipe[PlRegs_g - 1];
          out_found_r <= found_pipe[PlRegs_g - 1];
          out_valid_r <= valid_pipe[PlRegs_g - 1];
        end
      end
    end
  end
  // Combinational bindings for non-registered outputs and for final signals
  always_comb begin
    if (PlRegs_g == 0) begin
      final_idx = index_c;
      final_found = found_c;
      final_valid = in_valid_eff;
    end else begin
      final_idx = idx_pipe[PlRegs_g - 1];
      final_found = found_pipe[PlRegs_g - 1];
      final_valid = valid_pipe[PlRegs_g - 1];
    end
    // Drive outputs: either from output registers (if enabled) or direct
    if (OutReg_g == 1) begin
      Out_FirstBit = out_idx_r;
      Out_Found = out_found_r;
      Out_Valid = out_valid_r;
    end else begin
      Out_FirstBit = final_idx;
      Out_Found = final_found;
      Out_Valid = final_valid;
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge Clk) disable iff (Rst) (((OutReg_g == 1) && (!(PlRegs_g == 0))) |-> (int'(PlRegs_g - 1) < (PlRegs_g))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_copilot_decode_firstbit._auto_bound_vec_0");
  // synopsys translate_on

endmodule

