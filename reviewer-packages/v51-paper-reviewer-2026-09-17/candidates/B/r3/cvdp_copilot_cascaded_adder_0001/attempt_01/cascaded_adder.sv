// cascaded_adder.sv
module cascaded_adder #(
    parameter int IN_DATA_WIDTH = 16,
    parameter int IN_DATA_NS = 4
) (
    input  logic clk,
    input  logic rst_n,
    input  logic i_valid,
    input  logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] i_data,
    output logic o_valid,
    output logic [IN_DATA_WIDTH + $clog2(IN_DATA_NS) - 1:0] o_data
);

    // local output width
    localparam int OUT_WIDTH = IN_DATA_WIDTH + $clog2(IN_DATA_NS);

    // Stage registers
    logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] data_reg;
    logic valid_stage1;

    // Combinational sum of registered inputs
    logic [OUT_WIDTH-1:0] sum_comb;
    // temporary element holder
    logic [IN_DATA_WIDTH-1:0] elem;

    // Output registers (second pipeline stage)
    logic [OUT_WIDTH-1:0] out_reg;
    logic valid_stage2;

    // Register input when i_valid asserted (stage 1)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_reg <= '0;
            valid_stage1 <= 1'b0;
        end else begin
            if (i_valid) begin
                data_reg <= i_data;
                valid_stage1 <= 1'b1;
            end else begin
                valid_stage1 <= 1'b0;
            end
        end
    end

    // Cascaded addition (combinational) over the registered data
    always_comb begin
        sum_comb = '0;
        for (int i = 0; i < IN_DATA_NS; i++) begin
            // extract each element
            elem = data_reg[i*IN_DATA_WIDTH +: IN_DATA_WIDTH];
            // zero-extend elem to OUT_WIDTH before add to avoid width-expansion warning
            sum_comb = sum_comb + {{(OUT_WIDTH-IN_DATA_WIDTH){1'b0}}, elem};
        end
    end

    // Register output sum and valid (stage 2)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_reg <= '0;
            valid_stage2 <= 1'b0;
        end else begin
            out_reg <= sum_comb;
            valid_stage2 <= valid_stage1;
        end
    end

    // Assign outputs
    assign o_data = out_reg;
    assign o_valid = valid_stage2;

endmodule
