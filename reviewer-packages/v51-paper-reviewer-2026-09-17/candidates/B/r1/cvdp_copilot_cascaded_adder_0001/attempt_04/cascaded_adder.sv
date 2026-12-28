module cascaded_adder #(
    parameter int IN_DATA_WIDTH = 16,
    parameter int IN_DATA_NS = 4
) (
    input  logic clk,
    input  logic rst_n, // active-low asynchronous reset
    input  logic i_valid,
    input  logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] i_data,
    output logic o_valid,
    output logic [IN_DATA_WIDTH + $clog2(IN_DATA_NS) - 1 : 0] o_data
);

    localparam int OUT_WIDTH = IN_DATA_WIDTH + $clog2(IN_DATA_NS);

    // Two-stage pipeline: stage0 captures input, stage1 holds it for
    // combinational cascaded addition, then result is registered to output.
    logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] stage0_data, stage1_data;
    logic stage0_valid, stage1_valid, stage2_valid;

    logic [OUT_WIDTH-1:0] sum_comb;
    logic [OUT_WIDTH-1:0] o_data_reg;
    logic o_valid_reg;

    // Asynchronous active-low reset. Registers updated on rising edge.
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stage0_data <= '0;
            stage1_data <= '0;
            stage0_valid <= 1'b0;
            stage1_valid <= 1'b0;
            o_data_reg <= '0;
            o_valid_reg <= 1'b0;
        end else begin
            // latch input when valid
            if (i_valid) begin
                stage0_data <= i_data;
                stage0_valid <= 1'b1;
            end else begin
                stage0_valid <= 1'b0;
            end

            // shift pipeline
            stage1_data <= stage0_data;
            stage1_valid <= stage0_valid;

            // extra valid delay so output appears two cycles after input
            stage2_valid <= stage1_valid;

            // register the combinational sum computed from stage1_data
            // Note: sum_comb is combinational from stage1_data; capturing it
            // while stage2_valid is asserted yields a 2-cycle latency from
            // the original input capture.
            o_data_reg  <= sum_comb;
            o_valid_reg <= stage2_valid;
        end
    end

    // Combinational cascaded adder operating on stage1_data
    always_comb begin
        sum_comb = '0;
        for (int i = 0; i < IN_DATA_NS; i++) begin
            sum_comb = sum_comb + {{(OUT_WIDTH-IN_DATA_WIDTH){1'b0}}, stage1_data[i*IN_DATA_WIDTH +: IN_DATA_WIDTH]};
        end
    end

    assign o_valid = o_valid_reg;
    assign o_data  = o_data_reg;

endmodule
