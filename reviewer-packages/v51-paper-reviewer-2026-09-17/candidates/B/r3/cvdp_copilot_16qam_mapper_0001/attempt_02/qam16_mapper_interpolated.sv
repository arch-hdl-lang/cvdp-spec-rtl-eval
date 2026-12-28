/* verilator lint_off IMPLICITSTATIC */
/* verilator lint_off UNUSEDSIGNAL */
/* verilator lint_off WIDTHTRUNC */
module qam16_mapper_interpolated #(
    parameter int N = 4,
    parameter int IN_WIDTH = 4,   // fixed at 4 by contract
    parameter int OUT_WIDTH = 3   // fixed at 3 by contract
) (
    input  logic [N*IN_WIDTH-1:0] bits,
    output logic signed [(N + N/2)*OUT_WIDTH-1:0] I,
    output logic signed [(N + N/2)*OUT_WIDTH-1:0] Q
);

    // local derived params
    localparam int PAIRS = N / 2;
    localparam int ENTRIES = N + PAIRS; // total output entries

    // Per-symbol mapped outputs
    logic signed [OUT_WIDTH-1:0] mappedI [0:N-1];
    logic signed [OUT_WIDTH-1:0] mappedQ [0:N-1];

    // Intermediate sums (one bit wider)
    logic signed [OUT_WIDTH:0] sumI [0:PAIRS-1];
    logic signed [OUT_WIDTH:0] sumQ [0:PAIRS-1];

    // Interpolated (reduced back to OUT_WIDTH)
    logic signed [OUT_WIDTH-1:0] interpI [0:PAIRS-1];
    logic signed [OUT_WIDTH-1:0] interpQ [0:PAIRS-1];

    // Temporary linear array of output entries before packing
    logic signed [OUT_WIDTH-1:0] outI_entries [0:ENTRIES-1];
    logic signed [OUT_WIDTH-1:0] outQ_entries [0:ENTRIES-1];

    // 2-bit to amplitude mapping: 00->-3, 01->-1, 10->1, 11->3
    function automatic logic signed [OUT_WIDTH-1:0] map2(input logic [1:0] b);
        case (b)
            2'b00: map2 = -3;
            2'b01: map2 = -1;
            2'b10: map2 =  1;
            2'b11: map2 =  3;
            default: map2 = 0;
        endcase
    endfunction

    integer i, p, idx;
    int a_int, b_int;
    logic signed [31:0] msb_index;

    always_comb begin
        // Default assignments
        for (i = 0; i < N; i = i + 1) begin
            mappedI[i] = '0;
            mappedQ[i] = '0;
        end
        for (p = 0; p < PAIRS; p = p + 1) begin
            sumI[p] = '0;
            sumQ[p] = '0;
            interpI[p] = '0;
            interpQ[p] = '0;
        end
        for (i = 0; i < ENTRIES; i = i + 1) begin
            outI_entries[i] = '0;
            outQ_entries[i] = '0;
        end

        // Extract and map each input symbol. Symbol 0 is the most-significant chunk
        for (i = 0; i < N; i = i + 1) begin
            logic [IN_WIDTH-1:0] sym;
            // use big-endian packing: symbol 0 at MSB of bits vector
            sym = bits[(N-1 - i)*IN_WIDTH +: IN_WIDTH];

            // MSBs map to I: bits [IN_WIDTH-1 : IN_WIDTH-2]
            mappedI[i] = map2(sym[IN_WIDTH-1 -: 2]); // two MSBs

            // LSBs map to Q: bits [1:0]
            mappedQ[i] = map2(sym[1:0]);
        end

        // Compute interpolations and build entries array in order:
        // for each pair (a,b): entry0 = mapped(a), entry1 = interp(a,b), entry2 = mapped(b)
        for (p = 0; p < PAIRS; p = p + 1) begin
            a_int = 2*p;
            b_int = a_int + 1;

            sumI[p] = mappedI[a_int] + mappedI[b_int]; // OUT_WIDTH+1 bits
            sumQ[p] = mappedQ[a_int] + mappedQ[b_int];

            // Arithmetic mean (divide by 2)
            interpI[p] = sumI[p] >>> 1;
            interpQ[p] = sumQ[p] >>> 1;

            // place into linear entries
            idx = 3*p;
            outI_entries[idx + 0] = mappedI[a_int];
            outI_entries[idx + 1] = interpI[p];
            outI_entries[idx + 2] = mappedI[b_int];

            outQ_entries[idx + 0] = mappedQ[a_int];
            outQ_entries[idx + 1] = interpQ[p];
            outQ_entries[idx + 2] = mappedQ[b_int];
        end

        // Pack entries into vector outputs.
        // Place outI_entries[0] at MSB chunk and outI_entries[ENTRIES-1] at LSB.
        I = '0;
        Q = '0;
        for (i = 0; i < ENTRIES; i = i + 1) begin
            msb_index = (ENTRIES - i)*OUT_WIDTH - 1;
            I[msb_index -: OUT_WIDTH] = outI_entries[i];
            Q[msb_index -: OUT_WIDTH] = outQ_entries[i];
        end
    end

endmodule
