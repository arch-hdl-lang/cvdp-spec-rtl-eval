// qam16_mapper_interpolated.sv
// Combinational QAM16 mapper with interpolation
module qam16_mapper_interpolated #(
    parameter int N = 4,
    parameter int IN_WIDTH = 4,
    parameter int OUT_WIDTH = 3
) (
    input  logic [N*IN_WIDTH-1:0] bits,
    output logic [((N + N/2)*OUT_WIDTH)-1:0] I,
    output logic [((N + N/2)*OUT_WIDTH)-1:0] Q
);
    // Local params
    localparam int PAIRS = N/2;
    localparam int VALUES_PER_PAIR = 3; // mapped, interp, mapped
    localparam int TOTAL_VALUES = PAIRS * VALUES_PER_PAIR; // 3*N/2
    localparam int OUT_BUS_WIDTH = TOTAL_VALUES * OUT_WIDTH;

    // Sanity check (elaborate-time)
    initial begin
        if (IN_WIDTH != 4) begin
            $error("IN_WIDTH must be 4 for this module (got %0d)", IN_WIDTH);
        end
        if (OUT_WIDTH < 1) begin
            $error("OUT_WIDTH must be >= 1 (got %0d)", OUT_WIDTH);
        end
        if (N < 2 || (N % 2) != 0) begin
            $error("N must be >=2 and even (got %0d)", N);
        end
        if (OUT_BUS_WIDTH != ((N + N/2)*OUT_WIDTH)) begin
            $error("Internal bus width mismatch");
        end
    end

    // Per-symbol extraction
    logic [IN_WIDTH-1:0] sym [0:N-1];
    genvar si;
    generate
        for (si = 0; si < N; si = si + 1) begin : EXTRACT
            // LSB-first grouping: symbol 0 is bits[IN_WIDTH-1:0]
            assign sym[si] = bits[si*IN_WIDTH +: IN_WIDTH];
        end
    endgenerate

    // Mapping function: 2-bit to signed OUT_WIDTH value
    function automatic signed [OUT_WIDTH-1:0] map2;
        input logic [1:0] b;
        begin
            case (b)
                2'b00: map2 = -3;
                2'b01: map2 = -1;
                2'b10: map2 =  1;
                2'b11: map2 =  3;
                default: map2 = 0;
            endcase
        end
    endfunction

    // Mapped arrays
    wire signed [OUT_WIDTH-1:0] I_map [0:N-1];
    wire signed [OUT_WIDTH-1:0] Q_map [0:N-1];

    generate
        for (si = 0; si < N; si = si + 1) begin : MAPSYM
            // MSBs: [IN_WIDTH-1 : IN_WIDTH-2] map to I
            // LSBs: [1:0] map to Q
            wire [1:0] msb = sym[si][IN_WIDTH-1 -: 2];
            wire [1:0] lsb = sym[si][1:0];
            assign I_map[si] = map2(msb);
            assign Q_map[si] = map2(lsb);
        end
    endgenerate

    // Interpolation for each pair
    wire signed [OUT_WIDTH:0] I_sum [0:PAIRS-1]; // one bit wider
    wire signed [OUT_WIDTH:0] Q_sum [0:PAIRS-1];
    // Hold interpolated value one bit wider to avoid truncation warnings
    wire signed [OUT_WIDTH:0] I_interp_big [0:PAIRS-1];
    wire signed [OUT_WIDTH:0] Q_interp_big [0:PAIRS-1];

    genvar pj;
    generate
        for (pj = 0; pj < PAIRS; pj = pj + 1) begin : PAIR
            localparam int a = pj*2;
            localparam int b = pj*2 + 1;
            assign I_sum[pj] = I_map[a] + I_map[b];
            assign Q_sum[pj] = Q_map[a] + Q_map[b];
            // arithmetic right shift divides by 2
            assign I_interp_big[pj] = (I_sum[pj] >>> 1);
            assign Q_interp_big[pj] = (Q_sum[pj] >>> 1);
        end
    endgenerate

    // Pack outputs in order: mapped0, interp01, mapped1, mapped2, interp23, mapped3, ...
    // We use LSB-first packing: first value goes into bits [OUT_WIDTH-1:0]
    generate
        for (pj = 0; pj < PAIRS; pj = pj + 1) begin : PACK
            localparam int base_val = pj * VALUES_PER_PAIR; // index of first value in this pair
            localparam int idx_a = base_val + 0;
            localparam int idx_interp = base_val + 1;
            localparam int idx_b = base_val + 2;

            // mapped A
            assign I[idx_a*OUT_WIDTH +: OUT_WIDTH] = I_map[pj*2];
            assign Q[idx_a*OUT_WIDTH +: OUT_WIDTH] = Q_map[pj*2];
            // interp (take lower OUT_WIDTH bits of the wider interpolant)
            assign I[idx_interp*OUT_WIDTH +: OUT_WIDTH] = I_interp_big[pj][OUT_WIDTH-1:0];
            assign Q[idx_interp*OUT_WIDTH +: OUT_WIDTH] = Q_interp_big[pj][OUT_WIDTH-1:0];
            // mapped B
            assign I[idx_b*OUT_WIDTH +: OUT_WIDTH] = I_map[pj*2 + 1];
            assign Q[idx_b*OUT_WIDTH +: OUT_WIDTH] = Q_map[pj*2 + 1];
        end
    endgenerate

endmodule
