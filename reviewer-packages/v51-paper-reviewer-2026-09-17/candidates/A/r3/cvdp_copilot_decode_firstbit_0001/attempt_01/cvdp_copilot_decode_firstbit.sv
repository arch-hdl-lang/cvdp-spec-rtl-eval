//! ---
//! spec_md: doc/specs/cvdp_copilot_decode_firstbit.md
//! tags: [firstbit, priority-encoder, pipeline]
//! ---
//!
//! First-bit decoder: finds the index of the least-significant set bit in a
//! parameterized input vector. Supports optional input/output registering and a
//! configurable number of pipeline registers (PlRegs_g) to control latency.
/// First-bit (LSB) decoder with optional input/output registers and pipeline
/// depth control. Produces the index of the lowest set bit, a found flag, and
/// a valid qualifier.
module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int P2Width = 1 << BinBits_c
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  logic [InWidth_g-1:0] sample_data;
  logic sample_valid;
  logic [P2Width-1:0] data_padded;
  logic [P2Width-1:0] neg_data;
  logic [P2Width-1:0] low_one_hot;
  logic found_w;
  logic [BinBits_c-1:0] stage_idx;
  logic stage_found;
  logic stage_valid;
  // Derived sizes
  // next power-of-two >= InWidth_g
  // Ports
  // Optional input registers
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // Internal sampled input (either registered or direct)
  assign sample_data = InReg_g == 1 ? in_data_r : In_Data;
  assign sample_valid = InReg_g == 1 ? in_valid_r : In_Valid;
  // Zero-extend to the next power-of-two width for uniform processing
  assign data_padded = P2Width'($unsigned(sample_data));
  // Compute least-significant-one as one-hot: x & (-x)  (two's complement)
  assign neg_data = ($bits(~data_padded) > 1 ? $bits(~data_padded) : 1)'(~data_padded + 1);
  assign low_one_hot = data_padded & neg_data;
  assign found_w = low_one_hot != 0;
  // Combinational priority-to-index: scan one-hot to produce binary index
  logic [BinBits_c-1:0] first_idx_w;
  // Pipeline registers for index/found/valid (PlRegs_g stages)
  logic [PlRegs_g-1:0] [BinBits_c-1:0] idx_pipe;
  logic [PlRegs_g-1:0] found_pipe;
  logic [PlRegs_g-1:0] valid_pipe;
  // Stage-select wires: choose either last pipeline stage or combinational result
  assign stage_idx = PlRegs_g > 0 ? idx_pipe[PlRegs_g - 1] : first_idx_w;
  assign stage_found = PlRegs_g > 0 ? found_pipe[PlRegs_g - 1] : found_w;
  assign stage_valid = PlRegs_g > 0 ? valid_pipe[PlRegs_g - 1] : sample_valid;
  // Optional output registers
  logic [BinBits_c-1:0] out_idx_r;
  logic out_found_r;
  logic out_valid_r;
  // Drive outputs: either registered or combinational depending on OutReg_g
  assign Out_FirstBit = OutReg_g == 1 ? out_idx_r : stage_idx;
  assign Out_Found = OutReg_g == 1 ? out_found_r : stage_found;
  assign Out_Valid = OutReg_g == 1 ? out_valid_r : stage_valid;
  always_comb begin
    first_idx_w = 0;
    for (int i = 0; i <= P2Width - 1; i++) begin
      if (low_one_hot[i]) begin
        first_idx_w = BinBits_c'(i);
      end
    end
  end
  // Default clocked region
  always_ff @(posedge Clk or posedge Rst) begin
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
      // Sample inputs if InReg enabled
      if (InReg_g == 1) begin
        in_data_r <= In_Data;
        in_valid_r <= In_Valid;
      end
      // Advance pipeline: stage 0 captures current comb result
      if (PlRegs_g > 0) begin
        idx_pipe[0] <= first_idx_w;
        found_pipe[0] <= found_w;
        valid_pipe[0] <= sample_valid;
        for (int k = 1; k <= PlRegs_g - 1; k++) begin
          idx_pipe[k] <= idx_pipe[k - 1];
          found_pipe[k] <= found_pipe[k - 1];
          valid_pipe[k] <= valid_pipe[k - 1];
        end
      end
      // Update registered outputs when OutReg enabled
      if (OutReg_g == 1) begin
        out_idx_r <= stage_idx;
        out_found_r <= stage_found;
        out_valid_r <= stage_valid;
      end
    end
  end

endmodule

