//! ---
//! spec_md: doc/specs/cvdp_copilot_decode_firstbit.md
//! tags: [firstbit, priority-encoder, pipeline]
//! ---
//!
//! Parameterized first-set-bit (LSB) index encoder with optional input/output
//! registering and pipeline depth control (PlRegs_g). Pads inputs to the next
//! power-of-two when InWidth_g is not a power-of-two.
/// First-bit decoder top-level.
///
/// Finds the least-significant set bit index in In_Data. Supports optional
/// input/output registering and a configurable pipeline depth (PlRegs_g).
module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int Pw = 1 << BinBits_c
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  function automatic logic decode_found(input logic [Pw-1:0] d);
    decode_found = d != 0;
  endfunction
  
  function automatic logic [BinBits_c-1:0] decode_idx(input logic [Pw-1:0] d);
    for (int i = 0; i <= Pw - 1; i++) begin
      if (d[i]) begin
        return BinBits_c'($unsigned(i));
      end
    end
    return 0;
  endfunction
  
  logic [InWidth_g-1:0] sampled_data;
  logic sampled_valid;
  logic [Pw-1:0] data_p;
  logic found0;
  logic [BinBits_c-1:0] idx0;
  logic valid0;
  // Public parameters
  // Derived local parameters
  // padded width (next power of two)
  // Ports
  //! Implementation notes: input registering is optional (InReg_g). The core
  //! detection is combinational; results are shifted through PlRegs_g internal
  //! pipeline stages before optional output registering (OutReg_g).
  // Input sampling registers (always declared; used when InReg_g == 1)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // Pipeline storage (declare as a Vec sized by PlRegs_g)
  logic [PlRegs_g-1:0] [BinBits_c-1:0] idx_pipe;
  logic [PlRegs_g-1:0] found_pipe;
  logic [PlRegs_g-1:0] valid_pipe;
  // Optional output registers (declared unconditionally; used when OutReg_g ==1)
  logic [BinBits_c-1:0] out_idx_r;
  logic out_found_r;
  logic out_valid_r;
  // Decode whether any bit is set (combinational).
  // Decode the index of the least-significant set bit. Returns 0 when none set.
  // Convenience combinational views of the sampled input
  assign sampled_data = InReg_g == 1 ? in_data_r : In_Data;
  assign sampled_valid = InReg_g == 1 ? in_valid_r : In_Valid;
  // Pad to power-of-two width for internal decode
  assign data_p = Pw'($unsigned(sampled_data));
  // Core combinational decode results (before pipelining)
  assign found0 = decode_found(data_p);
  assign idx0 = decode_idx(data_p);
  assign valid0 = sampled_valid;
  // Default clock domain for sequential blocks in this module
  // Input registering and pipeline shifting
  // Pipeline shifting when PlRegs_g > 0
  // stage 0 loads combinational result
  // subsequent stages shift forward
  // Optional output registering
  // Final output assignments (combinational views). If OutReg_g == 1 the
  // registered outputs drive ports; otherwise the last pipeline stage or the
  // combinational result does.
  assign Out_FirstBit = OutReg_g == 1 ? out_idx_r : PlRegs_g > 0 ? idx_pipe[PlRegs_g - 1] : idx0;
  assign Out_Found = OutReg_g == 1 ? out_found_r : PlRegs_g > 0 ? found_pipe[PlRegs_g - 1] : found0;
  assign Out_Valid = OutReg_g == 1 ? out_valid_r : PlRegs_g > 0 ? valid_pipe[PlRegs_g - 1] : valid0;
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
      if (InReg_g == 1) begin
        in_data_r <= In_Data;
        in_valid_r <= In_Valid;
      end
      if (PlRegs_g > 0) begin
        idx_pipe[0] <= idx0;
        found_pipe[0] <= found0;
        valid_pipe[0] <= valid0;
        for (int i = 1; i <= PlRegs_g - 1; i++) begin
          idx_pipe[i] <= idx_pipe[i - 1];
          found_pipe[i] <= found_pipe[i - 1];
          valid_pipe[i] <= valid_pipe[i - 1];
        end
      end
      if (OutReg_g == 1) begin
        if (PlRegs_g > 0) begin
          out_idx_r <= idx_pipe[PlRegs_g - 1];
          out_found_r <= found_pipe[PlRegs_g - 1];
          out_valid_r <= valid_pipe[PlRegs_g - 1];
        end else begin
          out_idx_r <= idx0;
          out_found_r <= found0;
          out_valid_r <= valid0;
        end
      end
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge Clk) disable iff (Rst) (((OutReg_g == 1) && (PlRegs_g > 0)) |-> (int'(PlRegs_g - 1) < (PlRegs_g))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_copilot_decode_firstbit._auto_bound_vec_0");
  // synopsys translate_on

endmodule

