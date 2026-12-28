module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int Stages_c = PlRegs_g,
  localparam int EffStages_c = Stages_c > 0 ? Stages_c : 1
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  logic [InWidth_g-1:0] in_data_used;
  logic in_valid_used;
  // Ports
  // default reset for regs
  // Input registers (declared unconditionally; used when InReg_g != 0)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // pipeline stage parameters
  // pipeline registers (sized to at least 1 to keep declarations valid)
  logic [EffStages_c-1:0] [BinBits_c-1:0] idx_pipe;
  logic [EffStages_c-1:0] found_pipe;
  logic [EffStages_c-1:0] valid_pipe;
  // final output registers (declared unconditionally; used when OutReg_g set)
  logic [BinBits_c-1:0] out_idx_r;
  logic out_found_r;
  logic out_valid_r;
  // combinational view of the input (either registered or direct)
  assign in_data_used = InReg_g == 1 ? in_data_r : In_Data;
  assign in_valid_used = InReg_g == 1 ? in_valid_r : In_Valid;
  // detection wires
  logic detect_found;
  logic [BinBits_c-1:0] detect_index;
  logic seen;
  always_comb begin
    // scan from LSB upward and stop at the first set bit
    seen = 1'd0;
    detect_found = 1'd0;
    detect_index = BinBits_c'(0);
    for (int i = 0; i <= InWidth_g - 1; i++) begin
      if (!seen && in_data_used[i]) begin
        seen = 1'd1;
        detect_found = 1'd1;
        detect_index = BinBits_c'(i);
      end
    end
  end
  // Sequential logic: input registering and pipeline shifting
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      for (int __ri0 = 0; __ri0 < EffStages_c; __ri0++) begin
        found_pipe[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < EffStages_c; __ri0++) begin
        idx_pipe[__ri0] <= 0;
      end
      in_data_r <= 0;
      in_valid_r <= 0;
      out_found_r <= 0;
      out_idx_r <= 0;
      out_valid_r <= 0;
      for (int __ri0 = 0; __ri0 < EffStages_c; __ri0++) begin
        valid_pipe[__ri0] <= 0;
      end
    end else begin
      // input register stage
      if (InReg_g == 1) begin
        in_data_r <= In_Data;
        in_valid_r <= In_Valid;
      end
      // pipeline shift (only when stages > 0)
      if (Stages_c != 0) begin
        // stage 0 captures detector results
        idx_pipe[0] <= detect_index;
        found_pipe[0] <= detect_found;
        valid_pipe[0] <= in_valid_used;
        // shift remaining stages
        for (int i = 1; i <= Stages_c - 1; i++) begin
          idx_pipe[i] <= idx_pipe[i - 1];
          found_pipe[i] <= found_pipe[i - 1];
          valid_pipe[i] <= valid_pipe[i - 1];
        end
      end
      // optional output register capture
      if (OutReg_g == 1) begin
        if (Stages_c == 0) begin
          out_idx_r <= detect_index;
          out_found_r <= detect_found;
          out_valid_r <= in_valid_used;
        end else begin
          out_idx_r <= idx_pipe[Stages_c - 1];
          out_found_r <= found_pipe[Stages_c - 1];
          out_valid_r <= valid_pipe[Stages_c - 1];
        end
      end
    end
  end
  // output assignments
  always_comb begin
    if (OutReg_g == 1) begin
      Out_FirstBit = out_idx_r;
      Out_Found = out_found_r;
      Out_Valid = out_valid_r;
    end else if (Stages_c == 0) begin
      Out_FirstBit = detect_index;
      Out_Found = detect_found;
      Out_Valid = in_valid_used;
    end else begin
      Out_FirstBit = idx_pipe[Stages_c - 1];
      Out_Found = found_pipe[Stages_c - 1];
      Out_Valid = valid_pipe[Stages_c - 1];
    end
  end
  // synopsys translate_off
  // Auto-generated safety assertions (bounds / divide-by-zero)
  _auto_bound_vec_0: assert property (@(posedge Clk) disable iff (Rst) (((OutReg_g == 1) && (!(Stages_c == 0))) |-> (int'(Stages_c - 1) < (EffStages_c))))
    else $fatal(1, "BOUNDS VIOLATION: cvdp_copilot_decode_firstbit._auto_bound_vec_0");
  // synopsys translate_on

endmodule

