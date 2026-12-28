// priority_encoder_8x3.sv
// 8-to-3 priority encoder: outputs binary index of highest-priority set bit
// Priority: in[7] highest ... in[0] lowest. If no bits set, out = 3'b000.

module priority_encoder_8x3 (
    input  logic [7:0] in,
    output logic [2:0] out
);

    // Combinational priority encoder: update immediately on input change
    always_comb begin
        // default when no inputs are active
        out = 3'b000;
        if (in[7]) begin
            out = 3'b111;
        end else if (in[6]) begin
            out = 3'b110;
        end else if (in[5]) begin
            out = 3'b101;
        end else if (in[4]) begin
            out = 3'b100;
        end else if (in[3]) begin
            out = 3'b011;
        end else if (in[2]) begin
            out = 3'b010;
        end else if (in[1]) begin
            out = 3'b001;
        end else if (in[0]) begin
            out = 3'b000;
        end
    end

endmodule
