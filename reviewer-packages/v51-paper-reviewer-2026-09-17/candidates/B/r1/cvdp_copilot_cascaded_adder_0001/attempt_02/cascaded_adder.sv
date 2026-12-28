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

    // Pipeline registers: stage0 captures input when i_valid,
    // stage1 holds stage0 for combinational summation,
    // stage2 registers the combinational sum to the outputs.
    logic [IN_DATA_WIDTH*IN_DATA_NS-1:0] stage0_data, stage1_data;
    logic stage0_valid, stage1_valid;

    logic [OUT_WIDTH-1:0] sum_comb;
    // pipeline registers for the combinational sum to ensure two-cycle
    // latency: sum_stage captures combinational sum from stage1_data,
    // o_data_reg captures sum_stage on the following clock edge.
    logic [OUT_WIDTH-1:0] sum_stage;
    logic [OUT_WIDTH-1:0] o_data_reg;
    logic sum_valid, o_valid_reg;

    // Asynchronous reset, pipeline shifting and output register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            stage0_data <= '0;
            stage1_data <= '0;
            stage0_valid <= 1'b0;
            stage1_valid <= 1'b0;
            o_data_reg <= '0;
            o_valid_reg <= 1'b0;
        end else begin
            // Stage0: latch input only when i_valid asserted
            if (i_valid) begin
                stage0_data <= i_data;
                stage0_valid <= 1'b1;
            end else begin
                stage0_valid <= 1'b0;
            end

            // Stage1: shift previous stage0 into stage1
            stage1_data <= stage0_data;
            stage1_valid <= stage0_valid;

            // Output pipeline: capture combinational sum into an intermediate
            // register, then register it again to create the additional cycle
            // of latency required by the spec.
            sum_stage   <= sum_comb;
            o_data_reg  <= sum_stage;

            // Validity also delayed through two registers to match data
            sum_valid   <= stage1_valid;
            o_valid_reg <= sum_valid;
        end
    end

    // Combinational cascaded adder operating on stage1_data
    always_comb begin
        sum_comb = '0;
        for (int i = 0; i < IN_DATA_NS; i++) begin
            sum_comb = sum_comb + {{(OUT_WIDTH-IN_DATA_WIDTH){1'b0}}, stage1_data[i*IN_DATA_WIDTH +: IN_DATA_WIDTH]};
        end
    end

    // Output assignments
    assign o_valid = o_valid_reg;
    assign o_data  = o_data_reg;

endmodule
