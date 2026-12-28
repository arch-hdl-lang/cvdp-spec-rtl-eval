// qam16_demapper_interpolated.sv
// Combinational QAM16 demapper with interpolated error detection
module qam16_demapper_interpolated #(
    parameter int N = 4, // number of mapped symbols (must be even)
    parameter int OUT_WIDTH = 4, // fixed at 4
    parameter int IN_WIDTH = 3, // fixed at 3
    parameter int ERROR_THRESHOLD = 1
) (
    input  logic signed [((N + (N/2)) * IN_WIDTH) - 1:0] I,
    input  logic signed [((N + (N/2)) * IN_WIDTH) - 1:0] Q,
    output logic [N*OUT_WIDTH-1:0] bits,
    output logic error_flag
);
    // local parameters
    localparam int SEGMENTS = N + (N/2); // mapped + interpolated
    // temporary storage
    logic signed [IN_WIDTH-1:0] segI [0:SEGMENTS-1];
    logic signed [IN_WIDTH-1:0] segQ [0:SEGMENTS-1];

    // Extract segments from packed inputs. Assume first segment is MSB.
    genvar gi;
    generate
        for (gi = 0; gi < SEGMENTS; gi++) begin : EXTRACT
            // compute bitbase for segment gi (MSB-first ordering)
            localparam int base = (SEGMENTS - 1 - gi) * IN_WIDTH;
            // continuous assignments for extraction
            assign segI[gi] = $signed(I[base +: IN_WIDTH]);
            assign segQ[gi] = $signed(Q[base +: IN_WIDTH]);
        end
    endgenerate

    // helper function: map signed IN_WIDTH value to 2-bit code (module scope)
    function automatic logic [1:0] map_level(input logic signed [IN_WIDTH-1:0] val);
        begin
            if (val < 0) begin
                if (val <= -2)
                    map_level = 2'b00; // -3 region
                else
                    map_level = 2'b01; // -1 region
            end else begin
                if (val == 0)
                    map_level = 2'b10; // choose 1 region for zero
                else if (val >= 2)
                    map_level = 2'b11; // 3 region
                else
                    map_level = 2'b10; // 1 region
            end
        end
    endfunction

    // Internal outputs built with generate/continuous assignments
    // threshold as sized constant
    localparam logic signed [IN_WIDTH:0] TH = (IN_WIDTH+1)'(ERROR_THRESHOLD);
    // per-group error signals (packed for reduction)
    logic [(N/2)-1:0] error_gs;

    genvar gg;
    generate
        for (gg = 0; gg < (N/2); gg = gg + 1) begin : GROUP
            localparam int base = gg*3;
            localparam int sym0 = gg*2 + 0;
            localparam int sym1 = gg*2 + 1;

            // compute expected and diffs as wires
            wire signed [IN_WIDTH:0] sum_i_g = $signed(segI[base]) + $signed(segI[base+2]);
            wire signed [IN_WIDTH:0] expected_i_g = sum_i_g >>> 1;
            wire signed [IN_WIDTH:0] int_i_se_g = $signed({segI[base+1][IN_WIDTH-1], segI[base+1]});
            wire signed [IN_WIDTH:0] diff_i_g = int_i_se_g - expected_i_g;
            wire [IN_WIDTH:0] abs_diff_i_g = diff_i_g < 0 ? -diff_i_g : diff_i_g;

            wire signed [IN_WIDTH:0] sum_q_g = $signed(segQ[base]) + $signed(segQ[base+2]);
            wire signed [IN_WIDTH:0] expected_q_g = sum_q_g >>> 1;
            wire signed [IN_WIDTH:0] int_q_se_g = $signed({segQ[base+1][IN_WIDTH-1], segQ[base+1]});
            wire signed [IN_WIDTH:0] diff_q_g = int_q_se_g - expected_q_g;
            wire [IN_WIDTH:0] abs_diff_q_g = diff_q_g < 0 ? -diff_q_g : diff_q_g;

            assign error_gs[gg] = (abs_diff_i_g > TH) || (abs_diff_q_g > TH);

            // demap mapped symbols (base and base+2)
            assign bits[(N-1 - sym0)*OUT_WIDTH +: OUT_WIDTH] = { map_level(segI[base]), map_level(segQ[base]) };
            assign bits[(N-1 - sym1)*OUT_WIDTH +: OUT_WIDTH] = { map_level(segI[base+2]), map_level(segQ[base+2]) };
        end
    endgenerate

    // global error is OR of group errors
    assign error_flag = |error_gs;

endmodule
