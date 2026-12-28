/// 8x3 priority encoder (bit 7 highest priority -> bit 0 lowest)
/// Inputs:
///   in[7:0] : 8-bit input vector
/// Outputs:
///   out[2:0] : index of highest-priority set bit (7..0). If none set, 0.
///
/// Combinational: output updates immediately on any input change.
module priority_encoder_8x3 (
  input logic [7:0] in,
  output logic [2:0] out
);

  always_comb begin
    // priority from MSB (7) down to LSB (0)
    if (in[7]) begin
      out = 7;
    end else if (in[6]) begin
      out = 6;
    end else if (in[5]) begin
      out = 5;
    end else if (in[4]) begin
      out = 4;
    end else if (in[3]) begin
      out = 3;
    end else if (in[2]) begin
      out = 2;
    end else if (in[1]) begin
      out = 1;
    end else if (in[0]) begin
      out = 0;
    end else begin
      // default when no inputs are active
      out = 0;
    end
  end

endmodule

