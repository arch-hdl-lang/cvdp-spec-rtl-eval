/* verilator lint_off WIDTHEXPAND */
/* verilator lint_off WIDTHTRUNC */
/* verilator lint_off UNUSEDSIGNAL */
// Synchronous LIFO (stack) with parameterized data width and depth
module sync_lifo #(
    parameter int DATA_WIDTH = 8,
    parameter int ADDR_WIDTH = 3
) (
    input  logic                     clock,
    input  logic                     reset,    // synchronous, active high
    input  logic                     write_en,
    input  logic                     read_en,
    input  logic [DATA_WIDTH-1:0]    data_in,
    output logic                     empty,
    output logic                     full,
    output logic [DATA_WIDTH-1:0]    data_out
);

    localparam int DEPTH = 1 << ADDR_WIDTH;

    // stack pointer: number of elements currently stored (0..DEPTH)
    logic [ADDR_WIDTH:0] sp; // needs one extra bit to represent DEPTH

    // memory
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // combinational empty/full from pointer
    assign empty = (sp == '0);
    assign full  = (sp == DEPTH);

    // indexed helpers sized correctly for mem access
    logic [ADDR_WIDTH-1:0] write_idx;
    logic [ADDR_WIDTH-1:0] top_idx;
    logic [ADDR_WIDTH:0]    sp_minus1;

    always_comb begin
        write_idx = sp[ADDR_WIDTH-1:0];
        sp_minus1 = sp - 1;
        top_idx = sp_minus1[ADDR_WIDTH-1:0];
    end

    // synchronous operations
    integer i;
    always_ff @(posedge clock) begin
        if (reset) begin
            sp <= '0;
            data_out <= '0;
            // clear memory synchronously
            for (i = 0; i < DEPTH; i = i + 1) begin
                mem[i] <= '0;
            end
        end else begin
            // Both read and write asserted and stack not empty/full
            if (write_en && !full && read_en && !empty) begin
                // Read returns previous top; overwrite that slot with new data_in
                data_out <= mem[top_idx];
                mem[top_idx] <= data_in;
                // sp unchanged
            end else begin
                // Write only
                if (write_en && !full) begin
                    mem[write_idx] <= data_in;
                    sp <= sp + 1;
                end
                // Read only
                if (read_en && !empty) begin
                    data_out <= mem[top_idx];
                    sp <= sp - 1;
                end
                // If attempted write when full or read when empty: do nothing
            end
        end
    end

endmodule
