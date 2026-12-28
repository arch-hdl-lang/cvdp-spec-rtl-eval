module cvdp_copilot_decode_firstbit #(
  parameter int InWidth_g = 32,
  parameter int InReg_g = 1,
  parameter int OutReg_g = 1,
  parameter int PlRegs_g = 1,
  localparam int BinBits_c = $clog2(InWidth_g),
  localparam int P2 = 1 << BinBits_c
) (
  input logic Clk,
  input logic Rst,
  input logic [InWidth_g-1:0] In_Data,
  input logic In_Valid,
  output logic [BinBits_c-1:0] Out_FirstBit,
  output logic Out_Found,
  output logic Out_Valid
);

  logic [P2-1:0] data_ext;
  logic det_found;
  logic [BinBits_c-1:0] det_first;
  logic det_valid;
  logic [BinBits_c-1:0] pipe_first;
  logic pipe_found;
  logic pipe_valid;
  // derived params
  // next power-of-two >= InWidth_g
  // Scope-level defaults
  // Input registers (always declared; usage controlled by InReg_g)
  logic [InWidth_g-1:0] in_data_r;
  logic in_valid_r;
  // Wires that present the sampled/forwarded input to decoding logic
  logic [InWidth_g-1:0] data_s;
  logic valid_s;
  // Input register update (clocked when enabled)
  // Pad to power-of-two width (zero-extend to P2)
  assign data_ext = P2'($unsigned(data_s));
  // Find-first combinational (LSB priority) over data_ext
  logic found_comb;
  logic [BinBits_c-1:0] index_comb;
  // Qualify with valid: when not valid, treat as not found
  assign det_found = found_comb && valid_s;
  assign det_first = det_found ? index_comb : 0;
  assign det_valid = valid_s;
  // Pipeline stages (PlRegs_g). We provision up to BinBits_c stages and
  // use only the low PlRegs_g entries. This keeps declarations simple while
  // supporting the common evaluation point PlRegs_g=1.
  logic [BinBits_c-1:0] [BinBits_c-1:0] stage_first_r;
  logic [BinBits_c-1:0] stage_found_r;
  logic [BinBits_c-1:0] stage_valid_r;
  // stage 0 captures the detector outputs
  // propagate through remaining configured stages
  // pipeline output: either the last configured stage or direct detector
  assign pipe_first = PlRegs_g > 0 ? stage_first_r[PlRegs_g - 1] : det_first;
  assign pipe_found = PlRegs_g > 0 ? stage_found_r[PlRegs_g - 1] : det_found;
  assign pipe_valid = PlRegs_g > 0 ? stage_valid_r[PlRegs_g - 1] : det_valid;
  // Output registers (always declared; usage controlled by OutReg_g)
  logic [BinBits_c-1:0] out_first_r;
  logic out_found_r;
  logic out_valid_r;
  always_comb begin
    if (InReg_g == 1) begin
      data_s = in_data_r;
      valid_s = in_valid_r;
    end else begin
      data_s = In_Data;
      valid_s = In_Valid;
    end
  end
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      in_data_r <= 0;
      in_valid_r <= 0;
    end else begin
      if (InReg_g == 1) begin
        in_data_r <= In_Data;
        in_valid_r <= In_Valid;
      end
    end
  end
  always_comb begin
    found_comb = 1'b0;
    index_comb = 0;
    for (int i = 0; i <= P2 - 1; i++) begin
      if (!found_comb && data_ext[i]) begin
        found_comb = 1'b1;
        index_comb = BinBits_c'(i);
      end
    end
  end
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      for (int __ri0 = 0; __ri0 < BinBits_c; __ri0++) begin
        stage_first_r[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < BinBits_c; __ri0++) begin
        stage_found_r[__ri0] <= 0;
      end
      for (int __ri0 = 0; __ri0 < BinBits_c; __ri0++) begin
        stage_valid_r[__ri0] <= 0;
      end
    end else begin
      if (PlRegs_g > 0) begin
        stage_first_r[0] <= det_first;
        stage_found_r[0] <= det_found;
        stage_valid_r[0] <= det_valid;
        for (int s = 1; s <= PlRegs_g - 1; s++) begin
          stage_first_r[s] <= stage_first_r[s - 1];
          stage_found_r[s] <= stage_found_r[s - 1];
          stage_valid_r[s] <= stage_valid_r[s - 1];
        end
      end
    end
  end
  always_ff @(posedge Clk or posedge Rst) begin
    if (Rst) begin
      out_first_r <= 0;
      out_found_r <= 0;
      out_valid_r <= 0;
    end else begin
      if (OutReg_g == 1) begin
        out_first_r <= pipe_first;
        out_found_r <= pipe_found;
        out_valid_r <= pipe_valid;
      end
    end
  end
  always_comb begin
    if (OutReg_g == 1) begin
      Out_FirstBit = out_first_r;
      Out_Found = out_found_r;
      Out_Valid = out_valid_r;
    end else begin
      Out_FirstBit = pipe_first;
      Out_Found = pipe_found;
      Out_Valid = pipe_valid;
    end
  end

endmodule

