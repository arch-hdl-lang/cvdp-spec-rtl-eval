// qam16_demapper_interpolated.sv
module qam16_demapper_interpolated #(
    parameter int N = 4,
    parameter int OUT_WIDTH = 4,
    parameter int IN_WIDTH = 3,
    parameter int ERROR_THRESHOLD = 1
) (
    input  logic [(N + N/2)*IN_WIDTH-1:0] I,
    input  logic [(N + N/2)*IN_WIDTH-1:0] Q,
    output logic [N*OUT_WIDTH-1:0] bits,
    output logic error_flag
);
    // local widths
    localparam int SAMPLES = N + N/2;
    localparam int ERR_TH = ERROR_THRESHOLD;
    // helpers
    function automatic logic [1:0] level_to_bits(input logic signed [IN_WIDTH-1:0] v);
        // map numeric level to 2-bit code per spec: -3->00, -1->01, 1->10, 3->11
        // For intermediate/unknown values, choose nearest by boundary at -2,0,2
        if (v <= -(1 << (IN_WIDTH-1)) ) begin
            // unlikely underflow, clamp to 00
            level_to_bits = 2'b00;
        end else if (v <= -2) begin
            level_to_bits = 2'b00; // -3 region
        end else if (v < 0) begin
            level_to_bits = 2'b01; // -1 region
        end else if (v < 2) begin
            level_to_bits = 2'b10; // +1 region
        end else begin
            level_to_bits = 2'b11; // +3 region
        end
    endfunction

    // comb logic
    always_comb begin
        // predeclare variables (some tools require declarations before procedural statements)
        int start_total; // total input bits
        int bits_total;
        logic signed [IN_WIDTH-1:0] aI, iI, bI;
        logic signed [IN_WIDTH-1:0] aQ, iQ, bQ;
        logic signed [IN_WIDTH:0] aI_ext, bI_ext, sumI, expectI;
        logic signed [IN_WIDTH:0] aQ_ext, bQ_ext, sumQ, expectQ;
        logic signed [IN_WIDTH:0] iI_ext, iQ_ext;
        logic signed [IN_WIDTH:0] diffI_s, diffQ_s;
        logic [IN_WIDTH:0] abs_diffI, abs_diffQ;
        int abs_diffI_int, abs_diffQ_int;
        logic [1:0] i_bits_a, q_bits_a, i_bits_b, q_bits_b;
        int pos;
        int idx_a, idx_interp, idx_b;
        int start_a, start_i, start_b;
        int sym_idx_a, sym_idx_b;
        int start_sym_a, start_sym_b;

        // compute totals
        start_total = SAMPLES * IN_WIDTH;
        bits_total = N * OUT_WIDTH;

        bits = '0;
        error_flag = 1'b0;

        // iterate groups: each group has mapped0, interp, mapped1
        for (int g = 0; g < (N/2); g++) begin
            pos = g * 3; // sample index of mapped0

            // indices for sample positions
            idx_a = pos;       // mapped index 2*g
            idx_interp = pos+1;
            idx_b = pos+2;     // mapped index 2*g+1

            // bit start positions for slicing
            start_a = start_total - 1 - idx_a*IN_WIDTH;
            start_i = start_total - 1 - idx_interp*IN_WIDTH;
            start_b = start_total - 1 - idx_b*IN_WIDTH;

            // extract signed samples
            aI = $signed(I[start_a -: IN_WIDTH]);
            iI = $signed(I[start_i -: IN_WIDTH]);
            bI = $signed(I[start_b -: IN_WIDTH]);

            aQ = $signed(Q[start_a -: IN_WIDTH]);
            iQ = $signed(Q[start_i -: IN_WIDTH]);
            bQ = $signed(Q[start_b -: IN_WIDTH]);

            // extend and compute expected interpolated values (explicit sign-extend)
            aI_ext = {{1{aI[IN_WIDTH-1]}}, aI};
            bI_ext = {{1{bI[IN_WIDTH-1]}}, bI};
            sumI = aI_ext + bI_ext; expectI = sumI >>> 1;
            aQ_ext = {{1{aQ[IN_WIDTH-1]}}, aQ};
            bQ_ext = {{1{bQ[IN_WIDTH-1]}}, bQ};
            sumQ = aQ_ext + bQ_ext; expectQ = sumQ >>> 1;

            // actual interpolated extended (explicit sign-extend)
            iI_ext = {{1{iI[IN_WIDTH-1]}}, iI};
            iQ_ext = {{1{iQ[IN_WIDTH-1]}}, iQ};

            // compute absolute diffs
            diffI_s = iI_ext - expectI;
            diffQ_s = iQ_ext - expectQ;
            abs_diffI = (diffI_s < 0) ? -diffI_s : diffI_s;
            abs_diffQ = (diffQ_s < 0) ? -diffQ_s : diffQ_s;

            // compare with threshold (match widths)
            // widen abs diffs to int for clean comparison
            abs_diffI_int = { {(31-IN_WIDTH){1'b0}}, abs_diffI };
            abs_diffQ_int = { {(31-IN_WIDTH){1'b0}}, abs_diffQ };
            if (abs_diffI_int > ERR_TH || abs_diffQ_int > ERR_TH) begin
                error_flag = 1'b1;
            end

            // produce bits for mapped a (index 2*g)
            sym_idx_a = g*2;
            start_sym_a = bits_total - 1 - sym_idx_a*OUT_WIDTH;
            i_bits_a = level_to_bits(aI);
            q_bits_a = level_to_bits(aQ);
            bits[start_sym_a -: OUT_WIDTH] = {i_bits_a, q_bits_a};

            // produce bits for mapped b (index 2*g+1)
            sym_idx_b = g*2 + 1;
            start_sym_b = bits_total - 1 - sym_idx_b*OUT_WIDTH;
            i_bits_b = level_to_bits(bI);
            q_bits_b = level_to_bits(bQ);
            bits[start_sym_b -: OUT_WIDTH] = {i_bits_b, q_bits_b};
        end
    end
endmodule
