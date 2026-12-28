// priority_encoder_8x3.arch
// 8-to-3 priority encoder (bit 7 highest priority -> bit 0 lowest)
// Combinational: out updates immediately when `in` changes.
module priority_encoder_8x3 (
  input logic [7:0] in,
  output logic [2:0] out
);

  always_comb begin
    if (in[7]) begin
      out = 3'd7;
    end else if (in[6]) begin
      out = 3'd6;
    end else if (in[5]) begin
      out = 3'd5;
    end else if (in[4]) begin
      out = 3'd4;
    end else if (in[3]) begin
      out = 3'd3;
    end else if (in[2]) begin
      out = 3'd2;
    end else if (in[1]) begin
      out = 3'd1;
    end else if (in[0]) begin
      out = 3'd0;
    end else begin
      out = 3'd0;
    end
    // default when no input is active
  end

endmodule

