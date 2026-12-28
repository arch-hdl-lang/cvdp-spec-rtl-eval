//! ---
//! spec_md: doc/specs/cvdp_copilot_decode_firstbit.md
//! tags: [firstbit, priority-encoder, pipeline]
//! refs:
//!   - "CVDP first-bit decoder spec"
//! ---
//!
//! First-bit decoder: finds the index of the least-significant set bit in
//! a parameterized input vector. Supports optional input/output registers and
//! a configurable number of pipeline registers (PlRegs_g). Pads non-power-of-two
//! widths to the next power-of-two internally.
/// First-bit decoder top-level
///
/// Parameterized first-set-bit (LSB) index encoder with optional input/output
/// registering and pipeline depth control (PlRegs_g).
module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int PadWidth_c = 1 << BinBits_c
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  logic [InWidth_g-1:0] sampled_data;
  logic sampled_valid;
  logic [PadWidth_c-1:0] padded_data;
  logic comb_found;
  logic [BinBits_c-1:0] pipe_idx;
  logic pipe_found;
  logic pipe_valid;
  // Derived local params
  // Internal registers for optional input registering (always declared)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // Sampled signals (combinational alias)
  assign sampled_data = InReg_g == 1 ? in_data_r : In_Data;
  assign sampled_valid = InReg_g == 1 ? in_valid_r : In_Valid;
  // Pad to power-of-two width on the high side
  assign padded_data = PadWidth_c'(sampled_data);
  assign comb_found = padded_data != 0;
  // Combinational search for lowest set bit using a simple runtime loop
  logic [BinBits_c-1:0] comb_idx_w;
  logic comb_found_w;
  logic comb_valid_w;
  // scan LSB to MSB and capture first set bit
  // Stage registers: vector of depth PlRegs_g
  logic [PlRegs_g-1:0] [BinBits_c-1:0] stage_idx;
  logic [PlRegs_g-1:0] stage_found;
  logic [PlRegs_g-1:0] stage_valid;
  // Capture first stage and propagate through remaining stages
  // Last stage outputs (pipe signals)
  assign pipe_idx = stage_idx[PlRegs_g - 1];
  assign pipe_found = stage_found[PlRegs_g - 1];
  assign pipe_valid = stage_valid[PlRegs_g - 1];
  // Optional output registering
  logic [BinBits_c-1:0] out_idx_r;
  logic out_found_r;
  logic out_valid_r;
  assign Out_FirstBit = OutReg_g == 1 ? out_idx_r : pipe_idx;
  assign Out_Found = OutReg_g == 1 ? out_found_r : pipe_found;
  assign Out_Valid = OutReg_g == 1 ? out_valid_r : pipe_valid;
  always_comb begin
    comb_idx_w = 0;
    comb_found_w = 1'b0;
    comb_valid_w = sampled_valid;
    for (int i = 0; i <= PadWidth_c - 1; i++) begin
      if (!comb_found_w && padded_data[i]) begin
        comb_idx_w = BinBits_c'(i);
        comb_found_w = 1'b1;
      end
    end
  end
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        stage_found[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        stage_idx[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < PlRegs_g; __ri0++) begin
        stage_valid[__ri0] <= 0;
      end
    end else begin
      stage_idx[0] <= comb_idx_w;
      stage_found[0] <= comb_found_w;
      stage_valid[0] <= comb_valid_w;
      for (int s = 1; s <= PlRegs_g - 1; s++) begin
        stage_idx[s] <= stage_idx[s - 1];
        stage_found[s] <= stage_found[s - 1];
        stage_valid[s] <= stage_valid[s - 1];
      end
    end
  end
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      out_found_r <= 0;
      out_idx_r <= 0;
      out_valid_r <= 0;
    end else begin
      out_idx_r <= pipe_idx;
      out_found_r <= pipe_found;
      out_valid_r <= pipe_valid;
    end
  end
  // Register input sampling logic (if enabled)
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      in_data_r <= 0;
      in_valid_r <= 0;
    end else begin
      in_data_r <= In_Data;
      in_valid_r <= In_Valid;
    end
  end

endmodule

// Reset default when Rst asserted is handled by reg reset clauses above.
