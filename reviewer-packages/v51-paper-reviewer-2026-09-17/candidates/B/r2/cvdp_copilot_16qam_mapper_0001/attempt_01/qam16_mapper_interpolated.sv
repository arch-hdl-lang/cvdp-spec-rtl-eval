// qam16_mapper_interpolated.sv
module qam16_mapper_interpolated #(
    parameter int N = 4,
    parameter int IN_WIDTH = 4,
    parameter int OUT_WIDTH = 3
) (
    input  logic [N*IN_WIDTH-1:0] bits,
    output logic [(N + N/2)*OUT_WIDTH-1:0] I,
    output logic [(N + N/2)*OUT_WIDTH-1:0] Q
);
    // static checks (synthesis-friendly)
    initial begin
        if (IN_WIDTH != 4) $error("IN_WIDTH must be 4");
        if (OUT_WIDTH != 3) $error("OUT_WIDTH must be 3");
        if (N < 2) $error("N must be >= 2");
        if ((N % 2) != 0) $error("N must be even");
    end

    localparam int PAIRS = N/2;
    localparam int ELEMS = N + PAIRS; // 3 elements per pair collapsed to 3*PAIRS = N + PAIRS
    // OUT_BITS not needed directly; ELEMS and OUT_WIDTH provide sizes

    // internal mapped symbols
    logic signed [OUT_WIDTH-1:0] mapI [0:N-1];
    logic signed [OUT_WIDTH-1:0] mapQ [0:N-1];

    // interpolated temporaries (width OUT_WIDTH+1 to hold sum)
    logic signed [OUT_WIDTH:0] sumI [0:PAIRS-1];
    logic signed [OUT_WIDTH:0] sumQ [0:PAIRS-1];

    // elements arranged in output order
    logic signed [OUT_WIDTH-1:0] elemI [0:ELEMS-1];
    logic signed [OUT_WIDTH-1:0] elemQ [0:ELEMS-1];

    // helper mapping function from 2-bit index to signed amplitude
    function automatic logic signed [OUT_WIDTH-1:0] map2toSigned(input logic [1:0] b);
        case (b)
            2'b00: map2toSigned = -3;
            2'b01: map2toSigned = -1;
            2'b10: map2toSigned =  1;
            2'b11: map2toSigned =  3;
            default: map2toSigned = 0;
        endcase
    endfunction

    // combinational mapping and packing
    always_comb begin
        integer i; integer p; integer e; integer idx;
        // default clear
        for (i = 0; i < N; i++) begin
            mapI[i] = '0;
            mapQ[i] = '0;
        end
        for (p = 0; p < PAIRS; p++) begin
            sumI[p] = '0;
            sumQ[p] = '0;
        end
        for (e = 0; e < ELEMS; e++) begin
            elemI[e] = '0;
            elemQ[e] = '0;
        end

        // extract symbols and map
        for (i = 0; i < N; i++) begin
            logic [IN_WIDTH-1:0] sym;
            logic [1:0] msb;
            logic [1:0] lsb;
            sym = bits[i*IN_WIDTH +: IN_WIDTH];
            msb = sym[IN_WIDTH-1 -: 2]; // bits [3:2]
            lsb = sym[1:0];
            mapI[i] = map2toSigned(msb);
            mapQ[i] = map2toSigned(lsb);
        end

        // compute sums and elements per pair
        for (p = 0; p < PAIRS; p++) begin
            idx = 2*p;
            sumI[p] = mapI[idx] + mapI[idx+1];
            sumQ[p] = mapQ[idx] + mapQ[idx+1];

            // First mapped symbol
            elemI[3*p]     = mapI[idx];
            elemQ[3*p]     = mapQ[idx];
            // Interpolated value: average = (a+b)/2 -> take bits [OUT_WIDTH:1] of sum
            elemI[3*p+1]   = sumI[p][OUT_WIDTH:1];
            elemQ[3*p+1]   = sumQ[p][OUT_WIDTH:1];
            // Second mapped symbol
            elemI[3*p+2]   = mapI[idx+1];
            elemQ[3*p+2]   = mapQ[idx+1];
        end

        // pack into outputs; element 0 goes to least-significant OUT_WIDTH bits
        I = '0;
        Q = '0;
        for (e = 0; e < ELEMS; e++) begin
            I[e*OUT_WIDTH +: OUT_WIDTH] = elemI[e];
            Q[e*OUT_WIDTH +: OUT_WIDTH] = elemQ[e];
        end
    end

endmodule
