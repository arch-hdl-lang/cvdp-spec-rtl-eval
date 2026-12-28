// sync_lifo.sv
// Synchronous LIFO (stack) with parameterizable data width and depth
// verilator lint_off WIDTHTRUNC
// verilator lint_off WIDTHEXPAND
// verilator lint_off UNUSEDSIGNAL
module sync_lifo #(
    parameter int DATA_WIDTH = 8,
    parameter int ADDR_WIDTH = 3
) (
    input  logic                   clock,
    input  logic                   reset, // synchronous active-high
    input  logic                   write_en,
    input  logic                   read_en,
    input  logic [DATA_WIDTH-1:0]  data_in,
    output logic                   empty,
    output logic                   full,
    output logic [DATA_WIDTH-1:0]  data_out
);

    localparam int DEPTH = 1 << ADDR_WIDTH;

    // stack pointer: number of elements currently stored (0..DEPTH)
    logic [ADDR_WIDTH:0] sp_reg, sp_next;

    // storage
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // internal data_out register
    logic [DATA_WIDTH-1:0] data_out_reg, data_out_next;

    // memory write control computed combinationally
    logic write_mem_en;
    logic [ADDR_WIDTH:0] write_addr; // one-bit wider to avoid trunc warnings
    logic [DATA_WIDTH-1:0] write_data;

    // intermediate signals
    logic can_read;
    logic can_write;

    // combinational decision
    always_comb begin
        // defaults
        sp_next = sp_reg;
        data_out_next = data_out_reg;
        write_mem_en = 1'b0;
        write_addr = '0;
        write_data = '0;

        can_read = (sp_reg != 0) && read_en;
        can_write = (sp_reg != (1 << ADDR_WIDTH)) && write_en;

        if (can_read && can_write) begin
            // read then write: return old top, and push new data -> net sp unchanged
            data_out_next = mem[sp_reg-1];
            // write to the slot freed by the pop (sp_reg-1)
            write_mem_en = 1'b1;
            write_addr = sp_reg - 1;
            write_data = data_in;
            sp_next = sp_reg; // pop then push -> same count
        end else if (can_read) begin
            data_out_next = mem[sp_reg-1];
            sp_next = sp_reg - 1;
        end else if (can_write) begin
            // push at current sp
            write_mem_en = 1'b1;
            write_addr = sp_reg;
            write_data = data_in;
            sp_next = sp_reg + 1;
            // data_out held
            data_out_next = data_out_reg;
        end
        // else hold state
    end

    // synchronous logic and memory write
    integer i;
    always_ff @(posedge clock) begin
        if (reset) begin
            sp_reg <= '0;
            data_out_reg <= '0;
            // clear memory synchronously
            for (i = 0; i < DEPTH; i = i + 1)
                mem[i] <= '0;
        end else begin
            sp_reg <= sp_next;
            data_out_reg <= data_out_next;
            if (write_mem_en) begin
                mem[write_addr[ADDR_WIDTH-1:0]] <= write_data;
            end
        end
    end

    // outputs
    assign data_out = data_out_reg;
    assign empty = (sp_reg == 0);
    assign full  = (sp_reg == DEPTH);

endmodule
