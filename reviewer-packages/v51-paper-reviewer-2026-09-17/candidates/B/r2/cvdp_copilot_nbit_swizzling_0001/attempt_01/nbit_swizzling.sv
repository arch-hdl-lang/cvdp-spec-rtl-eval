// nbit_swizzling.sv
module nbit_swizzling #(parameter int DATA_WIDTH = 64) (
    input  logic [DATA_WIDTH-1:0] data_in,
    input  logic [1:0]           sel,
    output logic [DATA_WIDTH-1:0] data_out
);

// Parameter checks
initial begin
    if (DATA_WIDTH < 16) begin
        $error("DATA_WIDTH must be >= 16 (got %0d)", DATA_WIDTH);
    end
    if (DATA_WIDTH % 8 != 0) begin
        $error("DATA_WIDTH must be a multiple of 8 (got %0d)", DATA_WIDTH);
    end
end

// Combinational implementation
integer i, c, k;
int chunk_size;

always_comb begin
    // avoid latches: give chunk_size a default
    chunk_size = DATA_WIDTH;

    // default passthrough
    data_out = data_in;

    case (sel)
        2'b00: begin
            // reverse entire vector
            for (i = 0; i < DATA_WIDTH; i = i + 1) begin
                data_out[i] = data_in[DATA_WIDTH - 1 - i];
            end
        end

        2'b01: begin
            // divide into 2 chunks, reverse each chunk individually
            chunk_size = DATA_WIDTH / 2;
            for (c = 0; c < 2; c = c + 1) begin
                for (k = 0; k < chunk_size; k = k + 1) begin
                    data_out[c*chunk_size + k] = data_in[c*chunk_size + (chunk_size - 1 - k)];
                end
            end
        end

        2'b10: begin
            // divide into 4 chunks, reverse each chunk individually
            chunk_size = DATA_WIDTH / 4;
            for (c = 0; c < 4; c = c + 1) begin
                for (k = 0; k < chunk_size; k = k + 1) begin
                    data_out[c*chunk_size + k] = data_in[c*chunk_size + (chunk_size - 1 - k)];
                end
            end
        end

        2'b11: begin
            // divide into 8 chunks, reverse each chunk individually
            chunk_size = DATA_WIDTH / 8;
            for (c = 0; c < 8; c = c + 1) begin
                for (k = 0; k < chunk_size; k = k + 1) begin
                    data_out[c*chunk_size + k] = data_in[c*chunk_size + (chunk_size - 1 - k)];
                end
            end
        end

        default: begin
            data_out = data_in;
        end
    endcase
end

endmodule
