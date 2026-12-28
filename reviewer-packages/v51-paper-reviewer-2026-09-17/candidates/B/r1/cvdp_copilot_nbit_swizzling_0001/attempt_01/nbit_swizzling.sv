// nbit_swizzling.sv
// Parameterized module to perform selective bit reversal (swizzling)
module nbit_swizzling #(
    parameter int DATA_WIDTH = 64
) (
    input  logic [DATA_WIDTH-1:0] data_in,
    input  logic [1:0]           sel,
    output logic [DATA_WIDTH-1:0] data_out
);

// Parameter constraints check (simulation/compile-time warning/error)
initial begin
    if (DATA_WIDTH < 16) begin
        $error("DATA_WIDTH must be >= 16 (was %0d)", DATA_WIDTH);
    end
    if ((DATA_WIDTH % 8) != 0) begin
        $error("DATA_WIDTH must be a multiple of 8 (was %0d)", DATA_WIDTH);
    end
end

// Combinational implementation
always_comb begin
    int sections;
    int block_size;
    int s, i;
    logic [DATA_WIDTH-1:0] tmp;

    // initialize locals
    sections = 1;
    block_size = 0;

    // default: pass-through
    tmp = data_in;

    case (sel)
        2'b00: begin
            // reverse the entire input (one section)
            sections = 1;
        end

        2'b01: begin
            // two equal sections
            sections = 2;
        end

        2'b10: begin
            // four equal sections
            sections = 4;
        end

        2'b11: begin
            // eight equal sections
            sections = 8;
        end
        default: begin
            sections = 1;
        end
    endcase

    block_size = DATA_WIDTH / sections;

    // For each section, reverse bits inside that section
    if (block_size > 0) begin
        for (s = 0; s < sections; s = s + 1) begin
            for (i = 0; i < block_size; i = i + 1) begin
                tmp[s*block_size + i] = data_in[s*block_size + (block_size - 1 - i)];
            end
        end
    end

    data_out = tmp;
end

endmodule
