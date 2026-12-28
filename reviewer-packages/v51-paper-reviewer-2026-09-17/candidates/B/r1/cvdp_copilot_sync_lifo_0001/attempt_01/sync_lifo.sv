// Synchronous LIFO (stack) with parameterizable width and depth
module sync_lifo #(
    parameter int DATA_WIDTH = 8,
    parameter int ADDR_WIDTH = 3
) (
    input  logic                     clock,
    input  logic                     reset,     // synchronous, active high
    input  logic                     write_en,
    input  logic                     read_en,
    input  logic [DATA_WIDTH-1:0]    data_in,
    output logic                     empty,
    output logic                     full,
    output logic [DATA_WIDTH-1:0]   data_out
);

    localparam int DEPTH = (1 << ADDR_WIDTH);

    // Build a DEPTH constant with the same width as sp to avoid width-expansion warnings
    localparam logic [ADDR_WIDTH:0] ONE = { {ADDR_WIDTH{1'b0}}, 1'b1 };
    localparam logic [ADDR_WIDTH:0] DEPTH_L = (ONE << ADDR_WIDTH);

    // Stack pointer counts number of entries (0..DEPTH)
    logic [ADDR_WIDTH:0] sp; // one extra bit to represent full when sp==DEPTH

    // Memory array
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // Push and pop qualification
    logic push, pop;

    assign push = write_en && (sp != DEPTH_L);
    assign pop  = read_en  && (sp != '0);

    assign empty = (sp == '0);
    assign full  = (sp == DEPTH_L);

    // Index signals sized to address width for memory accesses
    logic [ADDR_WIDTH-1:0] write_idx;
    logic [ADDR_WIDTH-1:0] top_idx;
    assign write_idx = sp[ADDR_WIDTH-1:0];
    // compute top index within address width
    assign top_idx = sp[ADDR_WIDTH-1:0] - 1;

    // Sequential logic: synchronous reset, update pointer, memory and data_out
    always_ff @(posedge clock) begin
        if (reset) begin
            sp <= '0;
            data_out <= '0;
            // clear memory synchronously
            for (int i = 0; i < DEPTH; i++) begin
                mem[i] <= '0;
            end
        end else begin
            // Memory write on push (write occurs at current sp index)
            if (push) begin
                mem[write_idx] <= data_in;
            end

            // Read (pop): present top element to data_out and decrement sp
            if (pop) begin
                data_out <= mem[top_idx];
            end

            // Update stack pointer: sp + push - pop
            sp <= sp + (push ? 1 : 0) - (pop ? 1 : 0);
        end
    end

endmodule
