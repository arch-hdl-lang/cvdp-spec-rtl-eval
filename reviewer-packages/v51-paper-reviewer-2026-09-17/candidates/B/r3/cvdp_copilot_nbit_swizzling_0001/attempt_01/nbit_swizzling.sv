// nbit_swizzling.sv
// Parameterized selective bit-reversal per 2-bit sel.
// - sel=0: reverse entire DATA_WIDTH bits
// - sel=1: divide into 2 segments and reverse each segment's bits
// - sel=2: divide into 4 segments ...
// - sel=3: divide into 8 segments ...
// Combinational implementation.

/* verilator lint_off UNUSEDSIGNAL */

module nbit_swizzling #(
    parameter int DATA_WIDTH = 64
) (
    input  logic [DATA_WIDTH-1:0] data_in,
    input  logic [1:0]           sel,
    output logic [DATA_WIDTH-1:0] data_out
);

    // Validate parameter at elaboration time
    initial begin
        if (DATA_WIDTH < 16) begin
            $fatal(1, "nbit_swizzling: DATA_WIDTH must be >= 16 (got %0d)", DATA_WIDTH);
        end
        if ((DATA_WIDTH % 8) != 0) begin
            $fatal(1, "nbit_swizzling: DATA_WIDTH must be a multiple of 8 (got %0d)", DATA_WIDTH);
        end
    end

    // Combinational mapping: for each output bit position compute source index
    always_comb begin
        // local declarations must come before statements
        int seg_size;
        int seg;
        int offset;
        int in_idx;
        int pos;

        // default passthrough
        data_out = data_in;

        // compute segment size from sel: seg_size = DATA_WIDTH >> sel (sel in 0..3)
        seg_size = DATA_WIDTH >> sel; // sel 0->full width, 1->half, 2->quarter, 3->eighth

        // For each bit position compute its segment and reversed offset inside segment
        for (pos = 0; pos < DATA_WIDTH; pos = pos + 1) begin
            seg = pos / seg_size;
            offset = pos % seg_size;
            in_idx = seg * seg_size + (seg_size - 1 - offset);
            data_out[pos] = data_in[in_idx];
        end
    end

endmodule

/* verilator lint_on UNUSEDSIGNAL */
